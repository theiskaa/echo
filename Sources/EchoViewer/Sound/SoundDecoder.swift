import AVFAudio
import AudioToolbox
import EchoWire
import Foundation

/// Apple's Opus decoder for one setup, told its cookie, used only under the session's hearing lock: each packet of the
/// setup's length, in one frame or several, comes out as 32-bit float samples, interleaved, as many as the decoder
/// gives, which at a run's start may be fewer.
///
/// Unsafe: Audio Toolbox reads and writes through C pointers. The packet handed over, its description and the output
/// buffer are this decoder's own, allocated once at their largest and freed with it. The converter may read what it
/// was handed until it asks again, so the packet handed over is written only inside its call for input, the one moment
/// the converter is done with the last: nothing else writes it, whether a fill asks for input or not, and whether it
/// then succeeds or fails. A speaker's buffer is written or read only within the frames it holds, one plane a channel.
@safe
final class SoundDecoder {
  // What a call for input says when it has nothing more: none now, rather than the end of the sound.
  private static let noneNow: OSStatus = 1
  // A decode may first hand back what the converter held, then take the packet: never more than twice.
  private static let fills = 2

  /// The setup's channels.
  let channels: Int
  /// The samples a packet holds, in each channel.
  let frames: Int
  private let converter: AudioConverterRef
  private let handed: UnsafeMutableRawBufferPointer
  private let handedDescription: UnsafeMutablePointer<AudioStreamPacketDescription>
  private let output: UnsafeMutableBufferPointer<Float>
  // The packet to hand over at the converter's next call for input.
  private var pending: Data?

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
    unsafe handed = UnsafeMutableRawBufferPointer.allocate(byteCount: SoundPacket.longestOpus, alignment: 16)
    unsafe handedDescription = UnsafeMutablePointer.allocate(capacity: 1)
    unsafe output = UnsafeMutableBufferPointer.allocate(capacity: frames * channels)
  }

  deinit {
    unsafe AudioConverterDispose(converter)
    unsafe handed.deallocate()
    unsafe handedDescription.deallocate()
    unsafe output.deallocate()
  }

  /// Decodes one packet.
  ///
  /// - Parameter opus: The packet, at most one datagram's.
  /// - Returns: Its samples, interleaved, which may be none at a run's start; nil when it doesn't last the
  ///   setup's length, or the decoder failed on it.
  func decode(_ opus: Data) -> [Float]? {
    let room = unsafe handed.count
    guard opus.count <= room, OpusFraming.samples(in: opus) == frames else {
      return nil
    }
    pending = opus
    defer { pending = nil }
    var samples: [Float] = []
    for _ in 0..<Self.fills where pending != nil {
      guard let made = fill() else {
        return nil
      }
      samples += made
    }
    // A packet the converter never took is one it couldn't decode.
    return pending == nil ? samples : nil
  }

  /// Starts afresh, as at a new run after silence, so nothing of the run before carries into it.
  func reset() {
    pending = nil
    _ = unsafe AudioConverterReset(converter)
  }

  // One fill of up to a packet's frames; nil when the converter failed.
  private func fill() -> [Float]? {
    var made = UInt32(frames)
    let room = unsafe UInt32(output.count * MemoryLayout<Float>.size)
    var list = unsafe AudioBufferList(
      mNumberBuffers: 1,
      mBuffers: AudioBuffer(mNumberChannels: UInt32(channels), mDataByteSize: room, mData: output.baseAddress)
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
    guard status == noErr || status == Self.noneNow else {
      return nil
    }
    // As many frames as it says it made, the bytes it wrote hold, and the buffer has room for, whichever is least.
    let written = unsafe Int(min(list.mBuffers.mDataByteSize, room)) / (MemoryLayout<Float>.size * channels)
    let count = min(Int(made), written, frames) * channels
    return unsafe Array(output[0..<count])
  }

  /// Fills a speaker's buffer with a chunk: interleaved samples into one plane a channel.
  ///
  /// - Parameters:
  ///   - buffer: The buffer: 32-bit float, one plane a channel.
  ///   - chunk: The samples, interleaved, whole frames of the buffer's channels.
  /// - Returns: Whether it was filled: false for a buffer of another kind, or too small.
  static func fill(_ buffer: AVAudioPCMBuffer, with chunk: [Float]) -> Bool {
    let format = buffer.format
    let channels = Int(format.channelCount)
    let frames = channels > 0 ? chunk.count / channels : 0
    guard format.commonFormat == .pcmFormatFloat32, !format.isInterleaved, channels > 0,
      chunk.count == frames * channels, frames <= Int(buffer.frameCapacity),
      let planes = unsafe buffer.floatChannelData
    else {
      return false
    }
    for channel in 0..<channels {
      let plane = unsafe planes[channel]
      for frame in 0..<frames {
        unsafe plane[frame] = chunk[frame * channels + channel]
      }
    }
    buffer.frameLength = AVAudioFrameCount(frames)
    return true
  }

  /// The first channel of what a buffer holds.
  ///
  /// - Parameter buffer: The buffer: 32-bit float, one plane a channel.
  /// - Returns: Its samples; none for a buffer of another kind.
  static func firstChannel(of buffer: AVAudioPCMBuffer) -> [Float] {
    guard buffer.format.commonFormat == .pcmFormatFloat32, !buffer.format.isInterleaved,
      buffer.format.channelCount > 0, let planes = unsafe buffer.floatChannelData
    else {
      return []
    }
    let plane = unsafe planes[0]
    return unsafe Array(UnsafeBufferPointer(start: plane, count: Int(buffer.frameLength)))
  }

  // Hands the converter the pending packet, copied into the storage it is handed in now that it has asked again.
  private static let feed: AudioConverterComplexInputDataProc = { _, packets, data, descriptions, owner in
    guard let owner = unsafe owner else {
      unsafe packets.pointee = 0
      return noneNow
    }
    let decoder = unsafe Unmanaged<SoundDecoder>.fromOpaque(owner)
      .takeUnretainedValue()
    guard let packet = decoder.pending else {
      unsafe packets.pointee = 0
      return noneNow
    }
    decoder.pending = nil
    _ = unsafe decoder.handed.copyBytes(from: packet)
    unsafe decoder.handedDescription.pointee = AudioStreamPacketDescription(
      mStartOffset: 0,
      mVariableFramesInPacket: 0,
      mDataByteSize: UInt32(packet.count)
    )
    unsafe data.pointee.mBuffers.mData = decoder.handed.baseAddress
    unsafe data.pointee.mBuffers.mDataByteSize = UInt32(packet.count)
    unsafe data.pointee.mBuffers.mNumberChannels = 0
    unsafe descriptions?.pointee = decoder.handedDescription
    unsafe packets.pointee = 1
    return noErr
  }
}
