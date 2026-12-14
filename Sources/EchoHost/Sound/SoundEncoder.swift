import AudioToolbox
import EchoWire
import Foundation

/// Apple's Opus encoder for one profile, used only on the sound's capture queue: it takes what the Mac plays as it
/// comes, 48 kHz float samples, makes a packet each time a packet's worth is in, and marks the moment it falls silent,
/// after which nothing is made until it plays again.
///
/// Unsafe: Audio Toolbox reads and writes through C pointers. The input and output buffers are this encoder's own,
/// allocated once at their largest and freed with it. The converter may read what it was handed until it asks again,
/// so the input is two buffers taken in turn: the one written is never the one last handed over.
@safe
final class SoundEncoder {
  // What a call for input says when it has handed over its packet: none now, rather than the end of the sound.
  private static let handedOver: OSStatus = 1

  /// The bytes the viewer's decoder is told before the first packet.
  let cookie: Data
  private let converter: AudioConverterRef
  private let channels: Int
  private let frames: Int
  private let packetDuration: UInt64
  private var input: UnsafeMutableBufferPointer<Float>
  private var handedLast: UnsafeMutableBufferPointer<Float>
  private let output: UnsafeMutableRawBufferPointer
  private var waiting: [Float] = []
  private var waitingSince: UInt64 = 0
  private var playing = false
  private var handed = false

  /// An encoder for a profile; nil when Audio Toolbox has none.
  ///
  /// - Parameter profile: The profile.
  init?(profile: SoundProfile) {
    channels = profile.channels
    frames = profile.samplesPerPacket
    packetDuration = UInt64(frames) * 1_000_000_000 / UInt64(SoundProfile.sampleRate)
    var source = Self.pcm(channels: channels)
    var target = AudioStreamBasicDescription(
      mSampleRate: Double(SoundProfile.sampleRate),
      mFormatID: kAudioFormatOpus,
      mFormatFlags: 0,
      mBytesPerPacket: 0,
      mFramesPerPacket: UInt32(frames),
      mBytesPerFrame: 0,
      mChannelsPerFrame: UInt32(channels),
      mBitsPerChannel: 0,
      mReserved: 0
    )
    var made: AudioConverterRef?
    guard unsafe AudioConverterNew(&source, &target, &made) == noErr, let made = unsafe made else {
      return nil
    }
    var bitRate = UInt32(profile.bitRate)
    var largest: UInt32 = 0
    var size = UInt32(MemoryLayout<UInt32>.size)
    guard
      unsafe AudioConverterSetProperty(made, kAudioConverterEncodeBitRate, size, &bitRate) == noErr,
      unsafe AudioConverterGetProperty(made, kAudioConverterPropertyMaximumOutputPacketSize, &size, &largest) == noErr,
      largest > 0,
      let cookie = unsafe Self.cookie(of: made)
    else {
      unsafe AudioConverterDispose(made)
      return nil
    }
    unsafe converter = made
    self.cookie = cookie
    unsafe input = UnsafeMutableBufferPointer.allocate(capacity: frames * channels)
    unsafe handedLast = UnsafeMutableBufferPointer.allocate(capacity: frames * channels)
    unsafe output = UnsafeMutableRawBufferPointer.allocate(byteCount: Int(largest), alignment: 16)
  }

  deinit {
    unsafe AudioConverterDispose(converter)
    unsafe input.deallocate()
    unsafe handedLast.deallocate()
    unsafe output.deallocate()
  }

  /// Takes what the Mac played, interleaved by channel, from the host time of its first sample.
  ///
  /// - Parameters:
  ///   - samples: The samples, interleaved.
  ///   - time: The host time of the first, in nanoseconds.
  /// - Returns: What is ready to send, in order.
  func take(_ samples: [Float], at time: UInt64) -> [SoundChunk] {
    if waiting.isEmpty {
      waitingSince = time
    }
    waiting += samples
    var chunks: [SoundChunk] = []
    let packet = frames * channels
    while waiting.count >= packet {
      let at = waitingSince
      let silent = waiting[0..<packet].allSatisfy { $0 == 0 }
      if silent {
        if playing {
          chunks.append(.quiet(at: at))
        }
        playing = false
      } else if let opus = encode(waiting[0..<packet]) {
        chunks.append(.sound(opus, at: at))
        playing = true
      }
      waiting.removeFirst(packet)
      waitingSince = at + packetDuration
    }
    return chunks
  }

  // One packet's samples, or nil when the encoder failed or is still taking in its first.
  private func encode(_ samples: ArraySlice<Float>) -> [UInt8]? {
    unsafe swap(&input, &handedLast)
    _ = unsafe input.update(fromContentsOf: samples)
    handed = false
    var made: UInt32 = 1
    var description = AudioStreamPacketDescription()
    var list = unsafe AudioBufferList(
      mNumberBuffers: 1,
      mBuffers: AudioBuffer(
        mNumberChannels: UInt32(channels),
        mDataByteSize: UInt32(output.count),
        mData: output.baseAddress
      )
    )
    let status = unsafe AudioConverterFillComplexBuffer(
      converter,
      Self.feed,
      Unmanaged.passUnretained(self)
        .toOpaque(),
      &made,
      &list,
      &description
    )
    guard status == noErr || status == Self.handedOver, made == 1 else {
      return nil
    }
    let start = Int(description.mStartOffset)
    let count = Int(description.mDataByteSize)
    let room = unsafe output.count
    guard start >= 0, count > 0, start + count <= room else {
      return nil
    }
    return unsafe Array(UnsafeRawBufferPointer(rebasing: output[start..<(start + count)]))
  }

  // Hands the converter this encoder's one packet of samples, once a call.
  private static let feed: AudioConverterComplexInputDataProc = { _, packets, data, _, owner in
    guard let owner = unsafe owner else {
      unsafe packets.pointee = 0
      return handedOver
    }
    let encoder = unsafe Unmanaged<SoundEncoder>.fromOpaque(owner)
      .takeUnretainedValue()
    guard !encoder.handed else {
      unsafe packets.pointee = 0
      return handedOver
    }
    encoder.handed = true
    unsafe data.pointee.mBuffers.mData = UnsafeMutableRawPointer(encoder.input.baseAddress)
    unsafe data.pointee.mBuffers.mDataByteSize = UInt32(encoder.input.count * MemoryLayout<Float>.size)
    unsafe data.pointee.mBuffers.mNumberChannels = UInt32(encoder.channels)
    unsafe packets.pointee = UInt32(encoder.frames)
    return noErr
  }

  private static func cookie(of converter: AudioConverterRef) -> Data? {
    var size: UInt32 = 0
    let sizes = 1...UInt32(SoundSetup.longestCookie)
    guard
      unsafe AudioConverterGetPropertyInfo(converter, kAudioConverterCompressionMagicCookie, &size, nil) == noErr,
      sizes.contains(size)
    else {
      return nil
    }
    var bytes = [UInt8](repeating: 0, count: Int(size))
    guard unsafe AudioConverterGetProperty(converter, kAudioConverterCompressionMagicCookie, &size, &bytes) == noErr
    else {
      return nil
    }
    return Data(bytes.prefix(Int(size)))
  }

  /// Interleaved 32-bit float samples at 48 kHz.
  ///
  /// - Parameter channels: The number of channels.
  /// - Returns: The format.
  static func pcm(channels: Int) -> AudioStreamBasicDescription {
    let frameBytes = UInt32(MemoryLayout<Float>.size * channels)
    return AudioStreamBasicDescription(
      mSampleRate: Double(SoundProfile.sampleRate),
      mFormatID: kAudioFormatLinearPCM,
      mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked,
      mBytesPerPacket: frameBytes,
      mFramesPerPacket: 1,
      mBytesPerFrame: frameBytes,
      mChannelsPerFrame: UInt32(channels),
      mBitsPerChannel: 32,
      mReserved: 0
    )
  }
}
