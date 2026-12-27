import CoreMedia
import EchoWire
import VideoToolbox

/// The HEVC decoder, in hardware wherever one is free, giving 4:4:4 pictures Metal can read. It starts at a key frame
/// and starts again when the parameter sets change, as they do when the stream's size does. It owns its session, which
/// ends with it, so it is never copied.
struct FrameDecoder: ~Copyable {
  private var format: CMFormatDescription?
  private var session: VTDecompressionSession?

  /// Decodes one frame, at once.
  ///
  /// - Returns: The picture, or nil when it can't be decoded, such as before the first key frame.
  mutating func decode(_ frame: Frame) -> CVPixelBuffer? {
    if !frame.parameterSets.isEmpty {
      prepare(frame.parameterSets)
    }
    guard let format, let session else {
      return nil
    }
    let units = frame.units
    let picture: CVPixelBuffer? = CMReadOnlyDataBlockBuffer(units)
      .withUnsafeBlockBuffer { block in
        guard
          let sample = try? CMSampleBuffer(
            dataBuffer: block,
            formatDescription: format,
            numSamples: 1,
            sampleTimings: [],
            sampleSizes: [units.count]
          )
        else {
          return nil
        }
        return Self.decode(sample, with: session)
      }
    // A session that failed, on whichever frame, may fail again; the next key frame makes a new one.
    if picture == nil {
      Log.picture.error("A frame didn't decode; the decoder starts again at the next key frame")
      reset()
    }
    return picture
  }

  // Without the asynchronous flag, decoding finishes, and the handler runs, before the call returns.
  private static func decode(_ sample: CMSampleBuffer, with session: VTDecompressionSession) -> sending CVPixelBuffer? {
    nonisolated(unsafe) var picture: CVPixelBuffer?
    nonisolated(unsafe) var decoded = noErr
    let taken = VTDecompressionSessionDecodeFrame(session, sampleBuffer: sample, flags: [], infoFlagsOut: nil) {
      status,
      _,
      image,
      _,
      _,
      _ in
      unsafe decoded = status
      unsafe picture = image
    }
    let status = taken == noErr ? unsafe decoded : taken
    guard status == noErr else {
      Log.picture.error("The decoder failed: \(status, privacy: .public)")
      return nil
    }
    return unsafe picture
  }

  private mutating func prepare(_ parameterSets: [Data]) {
    let next: CMFormatDescription
    do {
      next = try CMFormatDescription(hevcParameterSets: parameterSets)
    } catch {
      Log.picture.error("A key frame's parameter sets couldn't be read: \(error, privacy: .public)")
      return
    }
    if session != nil, let format, CMFormatDescriptionEqual(format, otherFormatDescription: next) {
      return
    }
    reset()
    let attributes: [CFString: Any] = [
      kCVPixelBufferPixelFormatTypeKey: kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange,
      kCVPixelBufferIOSurfacePropertiesKey: [:] as CFDictionary,
      kCVPixelBufferMetalCompatibilityKey: true,
    ]
    // Asked for and not required: a Mac gives only so many hardware decoders at once (256 on an M5 Pro) and a
    // simulator none, and a picture decoded in software is better than none.
    let specification = [kVTVideoDecoderSpecification_EnableHardwareAcceleratedVideoDecoder: true]
    var made: VTDecompressionSession?
    // Unsafe: the session is written through a pointer to a local that outlives the call.
    let status = unsafe VTDecompressionSessionCreate(
      allocator: nil,
      formatDescription: next,
      decoderSpecification: specification as CFDictionary,
      imageBufferAttributes: attributes as CFDictionary,
      decompressionSessionOut: &made
    )
    guard status == noErr, let made else {
      Log.picture.error("The decoder couldn't start: \(status, privacy: .public)")
      return
    }
    if !Self.isInHardware(made) {
      Log.picture.notice("No hardware decoder was free, so the picture is decoded in software")
    }
    format = next
    session = made
    VTSessionSetProperty(made, key: kVTDecompressionPropertyKey_RealTime, value: kCFBooleanTrue)
  }

  private static func isInHardware(_ session: VTDecompressionSession) -> Bool {
    let key = kVTDecompressionPropertyKey_UsingHardwareAcceleratedVideoDecoder
    var answer: CFBoolean?
    // Unsafe: the answer is written through a pointer to a local that outlives the call.
    withUnsafeMutablePointer(to: &answer) { answer in
      _ = unsafe VTSessionCopyProperty(session, key: key, allocator: nil, valueOut: answer)
    }
    return answer == kCFBooleanTrue
  }

  private mutating func reset() {
    if let session {
      VTDecompressionSessionInvalidate(session)
    }
    session = nil
    format = nil
  }

  deinit {
    if let session {
      VTDecompressionSessionInvalidate(session)
    }
  }
}
