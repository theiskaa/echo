import CoreMedia

/// The samples in one of ScreenCaptureKit's sound buffers, as the encoder takes them: 32-bit floats, interleaved.
enum SoundSamples {
  /// A buffer's samples, interleaved; nil when it isn't 32-bit float at the channels asked for.
  ///
  /// - Parameters:
  ///   - sample: The buffer.
  ///   - channels: The channels asked for.
  /// - Returns: The samples, or nil.
  static func interleaved(_ sample: CMSampleBuffer, channels: Int) -> [Float]? {
    guard let format = sample.formatDescription?.audioStreamBasicDescription,
      format.mFormatID == kAudioFormatLinearPCM,
      format.mFormatFlags & kAudioFormatFlagIsFloat != 0,
      format.mBitsPerChannel == 32,
      Int(format.mChannelsPerFrame) == channels,
      let bytes = try? sample.dataBuffer?.dataBytes()
    else {
      return nil
    }
    let planar = format.mFormatFlags & kAudioFormatFlagIsNonInterleaved != 0
    return interleaved(Array(bytes), frames: sample.numSamples, channels: channels, planar: planar)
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
  static func interleaved(_ bytes: [UInt8], frames: Int, channels: Int, planar: Bool) -> [Float]? {
    let count = frames * channels
    guard frames > 0, channels > 0, bytes.count == count * 4 else {
      return nil
    }
    var samples = [Float](repeating: 0, count: count)
    for index in 0..<count {
      let at = index * 4
      let bits =
        UInt32(bytes[at]) | UInt32(bytes[at + 1]) << 8 | UInt32(bytes[at + 2]) << 16 | UInt32(bytes[at + 3]) << 24
      let place = planar ? (index % frames) * channels + index / frames : index
      samples[place] = Float(bitPattern: bits)
    }
    return samples
  }
}
