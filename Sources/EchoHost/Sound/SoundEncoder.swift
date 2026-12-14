import AudioToolbox
import EchoWire
import Foundation

/// Apple's Opus encoder for one profile, used only on the sound's capture queue: one packet's samples, 48 kHz floats
/// interleaved, in, one Opus packet out.
///
/// Unsafe: Audio Toolbox reads and writes through C pointers. The input handed over and the output buffer are this
/// encoder's own, allocated once at their largest and freed with it. The converter may read what it was handed until it
/// asks again, so the input handed over is written only inside its call for input, the one moment the converter is
/// done with the last: nothing else writes it, whether a fill asks for input or not, and whether it then succeeds or
/// fails. What it made is read only within the bytes the converter says it wrote.
@safe
final class SoundEncoder: SoundCodec {
  // What a call for input says when it has nothing more: none now, rather than the end of the sound.
  private static let noneNow: OSStatus = 1

  /// The bytes the viewer's decoder is told before the first packet.
  let cookie: Data
  /// The channels, interleaved.
  let channels: Int
  /// The samples a packet holds, in each channel.
  let frames: Int
  private let converter: AudioConverterRef
  private let handed: UnsafeMutableBufferPointer<Float>
  private let output: UnsafeMutableRawBufferPointer
  // The packet's samples to hand over at the converter's next call for input.
  private var pending: [Float]?

  /// An encoder for a profile; nil when Audio Toolbox has none.
  ///
  /// - Parameter profile: The profile.
  init?(profile: SoundProfile) {
    channels = profile.channels
    frames = profile.samplesPerPacket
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
    unsafe handed = UnsafeMutableBufferPointer.allocate(capacity: frames * channels)
    unsafe output = UnsafeMutableRawBufferPointer.allocate(byteCount: Int(largest), alignment: 16)
  }

  deinit {
    unsafe AudioConverterDispose(converter)
    unsafe handed.deallocate()
    unsafe output.deallocate()
  }

  /// Encodes one packet's samples.
  ///
  /// - Parameter samples: A packet's samples, interleaved.
  /// - Returns: The Opus packet, or nil when there aren't a packet's samples, or the encoder didn't take them, or made
  ///   none of them.
  func encode(_ samples: [Float]) -> [UInt8]? {
    guard samples.count == frames * channels else {
      return nil
    }
    pending = samples
    defer { pending = nil }
    var made: UInt32 = 1
    var description = AudioStreamPacketDescription()
    let room = unsafe UInt32(output.count)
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
      &description
    )
    // A packet made without taking these samples would be of others, and these lost: none is made of them.
    guard status == noErr || status == Self.noneNow, made == 1, pending == nil else {
      return nil
    }
    // The packet lies within what the converter wrote: its start first, then its length in what is left.
    let written = unsafe Int(min(list.mBuffers.mDataByteSize, room))
    let start = Int(description.mStartOffset)
    let count = Int(description.mDataByteSize)
    guard start >= 0, start < written, count > 0, count <= written - start else {
      return nil
    }
    return unsafe Array(UnsafeRawBufferPointer(rebasing: output[start..<(start + count)]))
  }

  /// Starts afresh, as at a new run after silence, so nothing of the run before carries into it.
  func reset() {
    pending = nil
    _ = unsafe AudioConverterReset(converter)
  }

  // Hands the converter the pending samples, copied into the storage it is handed in now that it has asked again.
  private static let feed: AudioConverterComplexInputDataProc = { _, packets, data, _, owner in
    guard let owner = unsafe owner else {
      unsafe packets.pointee = 0
      return noneNow
    }
    let encoder = unsafe Unmanaged<SoundEncoder>.fromOpaque(owner)
      .takeUnretainedValue()
    guard let samples = encoder.pending else {
      unsafe packets.pointee = 0
      return noneNow
    }
    encoder.pending = nil
    _ = unsafe encoder.handed.update(fromContentsOf: samples)
    unsafe data.pointee.mBuffers.mData = UnsafeMutableRawPointer(encoder.handed.baseAddress)
    unsafe data.pointee.mBuffers.mDataByteSize = UInt32(samples.count * MemoryLayout<Float>.size)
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
    // The property's size again, checked before the bytes are kept: never more than were read.
    guard sizes.contains(size), Int(size) <= bytes.count else {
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
