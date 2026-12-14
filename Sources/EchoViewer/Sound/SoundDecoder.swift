import AVFAudio
import AudioToolbox
import EchoWire
import Foundation

/// Apple's Opus decoder for one setup, told its cookie, used only by the session's one sound reader: each packet comes
/// out as 32-bit float samples, interleaved, as many as the decoder gives, which at the setup's start is fewer.
///
/// Unsafe: Audio Toolbox reads and writes through C pointers. The packet, its description and the output buffer are
/// this decoder's own, allocated once at their largest and freed with it. The converter may read what it was handed
/// until it asks again, so the packet and its description are two each, taken in turn: the one written is never the
/// one last handed over. A speaker's buffer is written only within the frames it was made with.
@safe
final class SoundDecoder {
  // What a call for input says when it has handed over its packet: none now, rather than the end of the sound.
  private static let handedOver: OSStatus = 1

  /// The setup's channels.
  let channels: Int
  /// The samples a packet holds, in each channel.
  let frames: Int
  private let converter: AudioConverterRef
  private var packet: UnsafeMutableRawBufferPointer
  private var handedPacket: UnsafeMutableRawBufferPointer
  private var description: UnsafeMutablePointer<AudioStreamPacketDescription>
  private var handedDescription: UnsafeMutablePointer<AudioStreamPacketDescription>
  private let output: UnsafeMutableBufferPointer<Float>
  private var handed = true

  /// A decoder for a setup; nil when Audio Toolbox has none, or won't take the cookie.
  ///
  /// - Parameter setup: The setup.
  init?(_ setup: SoundSetup) {
    channels = setup.profile.channels
    frames = setup.profile.samplesPerPacket
    var source = AudioStreamBasicDescription(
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
    let frameBytes = UInt32(MemoryLayout<Float>.size * channels)
    var target = AudioStreamBasicDescription(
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
    var made: AudioConverterRef?
    guard unsafe AudioConverterNew(&source, &target, &made) == noErr, let made = unsafe made else {
      return nil
    }
    var cookie = [UInt8](setup.cookie)
    let set = unsafe AudioConverterSetProperty(
      made,
      kAudioConverterDecompressionMagicCookie,
      UInt32(cookie.count),
      &cookie
    )
    guard set == noErr else {
      unsafe AudioConverterDispose(made)
      return nil
    }
    unsafe converter = made
    unsafe packet = UnsafeMutableRawBufferPointer.allocate(byteCount: SoundPacket.longestOpus, alignment: 16)
    unsafe handedPacket = UnsafeMutableRawBufferPointer.allocate(byteCount: SoundPacket.longestOpus, alignment: 16)
    unsafe description = UnsafeMutablePointer.allocate(capacity: 1)
    unsafe handedDescription = UnsafeMutablePointer.allocate(capacity: 1)
    unsafe output = UnsafeMutableBufferPointer.allocate(capacity: frames * channels)
  }

  deinit {
    unsafe AudioConverterDispose(converter)
    unsafe packet.deallocate()
    unsafe handedPacket.deallocate()
    unsafe description.deallocate()
    unsafe handedDescription.deallocate()
    unsafe output.deallocate()
  }

  /// Decodes one packet.
  ///
  /// - Parameter opus: The packet, at most one datagram's.
  /// - Returns: Its samples, interleaved; none when the decoder failed, or holds them back at the setup's start.
  func decode(_ opus: Data) -> [Float] {
    let room = unsafe packet.count
    guard !opus.isEmpty, opus.count <= room else {
      return []
    }
    unsafe swap(&packet, &handedPacket)
    unsafe swap(&description, &handedDescription)
    _ = unsafe packet.copyBytes(from: opus)
    unsafe description.pointee = AudioStreamPacketDescription(
      mStartOffset: 0,
      mVariableFramesInPacket: 0,
      mDataByteSize: UInt32(opus.count)
    )
    handed = false
    var made = UInt32(frames)
    let bytes = unsafe UInt32(output.count * MemoryLayout<Float>.size)
    var list = unsafe AudioBufferList(
      mNumberBuffers: 1,
      mBuffers: AudioBuffer(mNumberChannels: UInt32(channels), mDataByteSize: bytes, mData: output.baseAddress)
    )
    let status = unsafe AudioConverterFillComplexBuffer(
      converter,
      Self.feed,
      Unmanaged.passUnretained(self)
        .toOpaque(),
      &made,
      &list,
      nil
    )
    guard status == noErr || status == Self.handedOver else {
      return []
    }
    let count = min(Int(made), frames) * channels
    return unsafe Array(output[0..<count])
  }

  /// Samples as the speaker plays them: a buffer of one plane a channel.
  ///
  /// - Parameters:
  ///   - samples: The samples, interleaved.
  ///   - format: The speaker's format, of as many channels.
  /// - Returns: The buffer, or nil for no samples or a format of other channels.
  static func buffer(_ samples: [Float], in format: AVAudioFormat) -> AVAudioPCMBuffer? {
    let channels = Int(format.channelCount)
    let frames = channels > 0 ? samples.count / channels : 0
    guard frames > 0, let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frames)),
      let planes = unsafe buffer.floatChannelData
    else {
      return nil
    }
    for channel in 0..<channels {
      let plane = unsafe planes[channel]
      for frame in 0..<frames {
        unsafe plane[frame] = samples[frame * channels + channel]
      }
    }
    buffer.frameLength = AVAudioFrameCount(frames)
    return buffer
  }

  // Hands the converter this decoder's one packet, once a call.
  private static let feed: AudioConverterComplexInputDataProc = { _, packets, data, descriptions, owner in
    guard let owner = unsafe owner else {
      unsafe packets.pointee = 0
      return handedOver
    }
    let decoder = unsafe Unmanaged<SoundDecoder>.fromOpaque(owner)
      .takeUnretainedValue()
    guard !decoder.handed else {
      unsafe packets.pointee = 0
      return handedOver
    }
    decoder.handed = true
    unsafe data.pointee.mBuffers.mData = decoder.packet.baseAddress
    unsafe data.pointee.mBuffers.mDataByteSize = decoder.description.pointee.mDataByteSize
    unsafe data.pointee.mBuffers.mNumberChannels = 0
    unsafe descriptions?.pointee = decoder.description
    unsafe packets.pointee = 1
    return noErr
  }
}
