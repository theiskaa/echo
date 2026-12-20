import AVFAudio

/// Unsafe: Audio Toolbox hands each buffer as C pointers. A speaker's buffer is written or read only within the frames
/// it holds, one plane a channel.
extension SoundSpeaker {
  /// A speaker's source of sound, which asks the feed for each buffer it plays on the speaker's own thread and copies
  /// it out, one plane a channel.
  ///
  /// - Parameters:
  ///   - format: The format it plays: 32-bit float, one plane a channel.
  ///   - feed: What it plays.
  /// - Returns: The source.
  static func speakerSource(_ format: AVAudioFormat, playing feed: SoundFeed) -> AVAudioSourceNode {
    let channels = feed.channels
    return unsafe AVAudioSourceNode(format: format) { silent, _, frameCount, list in
      let frames = Int(frameCount)
      feed.render(frames) { samples, from, count in
        let planes = unsafe UnsafeMutableAudioBufferListPointer(list)
        for plane in 0..<min(planes.count, channels) {
          let buffer = unsafe planes[plane]
          guard let data = unsafe buffer.mData?.assumingMemoryBound(to: Float.self) else {
            continue
          }
          let room = unsafe Int(buffer.mDataByteSize) / MemoryLayout<Float>.size
          for frame in 0..<max(min(count, room - from), 0) {
            unsafe data[from + frame] = samples[frame * channels + plane]
          }
        }
      }
      unsafe silent.pointee = false
      return noErr
    }
  }

  #if DEBUG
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
  #endif
}
