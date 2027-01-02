import CoreMedia
import EchoLink
import VideoToolbox

/// The hardware HEVC encoder, without frame reordering. A class, as its session is VideoToolbox's and ends with it.
final class FrameEncoder {
  private let session: VTCompressionSession
  private let mode: VideoMode
  private var bitRate = AverageBitRate()
  private var count: Int64 = 0

  /// Creates an encoder for pictures of one size.
  ///
  /// - Parameters:
  ///   - width: The width in pixels.
  ///   - height: The height in pixels.
  ///   - mode: The converter's colour sampling and the matching rate control.
  init?(width: Int, height: Int, mode: VideoMode = .current) {
    self.mode = mode
    var specification: [CFString: Any] = [kVTVideoEncoderSpecification_RequireHardwareAcceleratedVideoEncoder: true]
    // The Intel Mac Pro refuses the low-latency specification with -12902 even for HEVC Main.
    if case .main444 = mode {
      specification[kVTVideoEncoderSpecification_EnableLowLatencyRateControl] = true
    }
    var session: VTCompressionSession?
    // Unsafe: the session is written through a pointer to a local that outlives the call.
    let status = unsafe VTCompressionSessionCreate(
      allocator: nil,
      width: Int32(width),
      height: Int32(height),
      codecType: kCMVideoCodecType_HEVC,
      encoderSpecification: specification as CFDictionary,
      imageBufferAttributes: nil,
      compressedDataAllocator: nil,
      outputCallback: nil,
      refcon: nil,
      compressionSessionOut: &session
    )
    guard status == noErr, let session else {
      Log.picture.error("The hardware encoder couldn't start: \(status, privacy: .public)")
      return nil
    }
    var properties: [(CFString, Any)] = [
      (kVTCompressionPropertyKey_RealTime, true),
      (kVTCompressionPropertyKey_AllowFrameReordering, false),
    ]
    switch mode {
    case .main444:
      // Apple's header omits the 4:4:4 profiles. The closest named constant is Main42210.
      properties.append((kVTCompressionPropertyKey_ProfileLevel, "HEVC_Main444_AutoLevel"))
    case .main420:
      properties.append((kVTCompressionPropertyKey_ProfileLevel, kVTProfileLevel_HEVC_Main_AutoLevel))
      properties.append((kVTCompressionPropertyKey_AverageBitRate, bitRate.current))
      // At 30 fps expected, the Mac Pro's 1080p probe returned each frame without waiting for the next one.
      properties.append((kVTCompressionPropertyKey_ExpectedFrameRate, 30))
    }
    // Key frames only when asked: one costs as much as twenty typing frames.
    properties.append((kVTCompressionPropertyKey_MaxKeyFrameInterval, Int32.max))
    for (property, value) in properties {
      let status = VTSessionSetProperty(session, key: property, value: value as CFTypeRef)
      guard status == noErr else {
        Log.picture.error("The encoder refused \(property as String, privacy: .public): \(status, privacy: .public)")
        VTCompressionSessionInvalidate(session)
        return nil
      }
    }
    let prepared = VTCompressionSessionPrepareToEncodeFrames(session)
    guard prepared == noErr else {
      Log.picture.error("The hardware encoder couldn't prepare: \(prepared, privacy: .public)")
      VTCompressionSessionInvalidate(session)
      return nil
    }
    self.session = session
  }

  /// Encodes one picture; `done` gets the frame, or nil when the encoder dropped it, on the encoder's thread.
  ///
  /// - Parameters:
  ///   - picture: A converted picture of this encoder's size and colour sampling.
  ///   - request: Which frame it becomes, and how.
  ///   - done: Receives the result.
  func encode(_ picture: CVPixelBuffer, as request: EncodeRequest, done: @escaping @Sendable (EncodedFrame?) -> Void) {
    var options: [CFString: Any] = [kVTEncodeFrameOptionKey_ForceKeyFrame: request.key]
    let timestamp: CMTime
    switch mode {
    case .main444:
      options[kVTEncodeFrameOptionKey_BaseFrameQP] = Int(request.qp)
      count += 1
      timestamp = CMTime(value: count, timescale: 60)
    case .main420:
      bitRate.adjust(to: request.bytesPerSecond) { target in
        let status = VTSessionSetProperty(
          session,
          key: kVTCompressionPropertyKey_AverageBitRate,
          value: target as CFTypeRef
        )
        if status != noErr {
          Log.picture.error("The encoder kept its previous bit rate: \(status, privacy: .public)")
        }
        return status == noErr
      }
      // AverageBitRate budgets by elapsed presentation time. A capped viewer may receive only 15 fps,
      // and a key frame requested on a still screen can reuse a picture captured long ago.
      timestamp = CMTime(value: Int64(clamping: HostTime.now()), timescale: 1_000_000_000)
    }
    let status = VTCompressionSessionEncodeFrame(
      session,
      imageBuffer: picture,
      presentationTimeStamp: timestamp,
      duration: .invalid,
      frameProperties: options as CFDictionary,
      infoFlagsOut: nil
    ) { status, _, sample in
      guard status == noErr, let sample else {
        done(nil)
        return
      }
      done(Self.frame(from: sample, request))
    }
    if status != noErr {
      done(nil)
    }
  }

  private static func frame(from sample: CMSampleBuffer, _ request: EncodeRequest) -> EncodedFrame? {
    guard let block = sample.dataBuffer, let units = units(of: block) else {
      return nil
    }
    let isKey = sample.sampleAttachments.first?[.notSync] as? Bool != true
    let parameterSets = isKey ? sample.formatDescription.map { Array($0.parameterSets) } ?? [] : []
    return EncodedFrame(
      id: request.id,
      generation: request.generation,
      qp: request.qp,
      isKey: isKey,
      isSharpening: request.sharpening,
      parameterSets: parameterSets,
      units: units,
      capturedAt: request.capturedAt,
      encodedAt: HostTime.now()
    )
  }

  // The encoder's output in place, without a copy: the only copy of compressed bytes is into the message that leaves.
  private static func units(of block: CMBlockBuffer) -> Data? {
    var length = 0
    var pointer: UnsafeMutablePointer<CChar>?
    // Unsafe: the pointer is into `block`, which the deallocator keeps alive for as long as the data lives.
    guard CMBlockBufferIsRangeContiguous(block, atOffset: 0, length: 0),
      unsafe CMBlockBufferGetDataPointer(
        block,
        atOffset: 0,
        lengthAtOffsetOut: nil,
        totalLengthOut: &length,
        dataPointerOut: &pointer
      ) == kCMBlockBufferNoErr,
      let pointer = unsafe pointer
    else {
      return try? block.dataBytes()
    }
    return unsafe Data(bytesNoCopy: pointer, count: length, deallocator: .custom { _, _ in _ = block })
  }

  deinit {
    VTCompressionSessionInvalidate(session)
  }
}
