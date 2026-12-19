import CoreMedia
import EchoWire

/// The samples in one of ScreenCaptureKit's sound buffers, as the encoder takes them: 32-bit floats at 48 kHz,
/// interleaved, at the profile's channels. A buffer of more channels is mixed down to one, or to its first two; one
/// of a single channel is played on both. A buffer that isn't 48 kHz linear 32-bit float, little-endian, packed one
/// sample after another, can't be sent as it is. A sample that isn't a number, or is infinite, is taken as silence.
enum SoundSamples {
  /// What a buffer holds, read.
  enum Read: Equatable {
    /// Its samples, interleaved, at the channels asked for.
    case samples([Float])
    /// Its bytes aren't the frames' worth, or it holds none: it is skipped.
    case unreadable
    /// It isn't in a form the encoder takes: the capture can't go on.
    case unsupported
  }

  /// A buffer's samples.
  ///
  /// - Parameters:
  ///   - sample: The buffer.
  ///   - channels: The channels asked for.
  /// - Returns: What it holds.
  static func read(_ sample: CMSampleBuffer, channels: Int) -> Read {
    guard let format = sample.formatDescription?.audioStreamBasicDescription else {
      return .unreadable
    }
    guard let planar = layout(format) else {
      return .unsupported
    }
    guard let bytes = try? sample.dataBuffer?.dataBytes() else {
      return .unreadable
    }
    let made = Int(format.mChannelsPerFrame)
    guard let samples = interleaved(bytes, frames: sample.numSamples, channels: made, planar: planar) else {
      return .unreadable
    }
    return .samples(fit(samples, from: made, to: channels))
  }

  /// Whether a format is one channel after another, or nil when it isn't one the encoder takes.
  ///
  /// - Parameter format: The format.
  /// - Returns: Whether it is planar, or nil.
  static func layout(_ format: AudioStreamBasicDescription) -> Bool? {
    let flags = format.mFormatFlags
    let unsupported = kAudioFormatFlagIsBigEndian | kAudioFormatFlagIsSignedInteger
    let planar = flags & kAudioFormatFlagIsNonInterleaved != 0
    // Packed: a frame's bytes are its samples' four each, in one channel's plane or across them all.
    let frameBytes = UInt32(MemoryLayout<Float>.size) * (planar ? 1 : format.mChannelsPerFrame)
    guard format.mFormatID == kAudioFormatLinearPCM,
      format.mSampleRate == Double(SoundProfile.sampleRate),
      flags & kAudioFormatFlagIsFloat != 0,
      flags & unsupported == 0,
      format.mBitsPerChannel == 32,
      format.mChannelsPerFrame > 0,
      format.mFramesPerPacket == 1,
      format.mBytesPerFrame == frameBytes,
      format.mBytesPerPacket == frameBytes
    else {
      return nil
    }
    return planar
  }

  /// Little-endian 32-bit floats, one channel after another or already interleaved, interleaved; nil when the bytes
  /// aren't the frames' worth.
  ///
  /// - Parameters:
  ///   - bytes: The bytes.
  ///   - frames: The frames they hold.
  ///   - channels: The channels in each frame.
  ///   - planar: Whether each channel's samples come together.
  /// - Returns: The samples, interleaved.
  static func interleaved(_ bytes: some Collection<UInt8>, frames: Int, channels: Int, planar: Bool) -> [Float]? {
    let count = frames * channels
    guard frames > 0, channels > 0, bytes.count == count * 4 else {
      return nil
    }
    var samples = [Float](repeating: 0, count: count)
    var at = bytes.startIndex
    for index in 0..<count {
      var bits: UInt32 = 0
      for shift in stride(from: 0, to: 32, by: 8) {
        bits |= UInt32(bytes[at]) << UInt32(shift)
        at = bytes.index(after: at)
      }
      let place = planar ? (index % frames) * channels + index / frames : index
      let sample = Float(bitPattern: bits)
      samples[place] = sample.isFinite ? sample : 0
    }
    return samples
  }

  /// Samples of one count of channels at another: the same, mixed down to one, the first two, or one played on two.
  ///
  /// - Parameters:
  ///   - samples: The samples, interleaved.
  ///   - made: The channels they have.
  ///   - wanted: The channels wanted.
  /// - Returns: The samples at the channels wanted.
  static func fit(_ samples: [Float], from made: Int, to wanted: Int) -> [Float] {
    guard made != wanted, made > 0, wanted > 0 else {
      return samples
    }
    let frames = samples.count / made
    var fitted = [Float](repeating: 0, count: frames * wanted)
    for frame in 0..<frames {
      let at = frame * made
      if wanted == 1 {
        var sum: Float = 0
        for channel in 0..<made {
          sum += samples[at + channel]
        }
        fitted[frame] = sum / Float(made)
      } else {
        for channel in 0..<wanted {
          fitted[frame * wanted + channel] = samples[at + min(channel, made - 1)]
        }
      }
    }
    return fitted
  }
}
