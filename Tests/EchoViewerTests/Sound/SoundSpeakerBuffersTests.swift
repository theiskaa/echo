import AVFAudio
import Synchronization
import Testing

@testable import EchoViewer

/// The speaker's buffers: what its source copies out of the feed, one plane a channel, rendered offline with no
/// device, and the first channel a debug build's check reads back.
struct SoundSpeakerBuffersTests {
  // A pull that numbers its frames on from the last, from 1, each channel after the first the negative of the one
  // before it times its number, and silence when `silent`.
  private static func numbering(channels: Int, silent: Bool = false) -> SoundOutput.Pull {
    let next = Mutex(1)
    return { chunk, frames in
      next.withLock { next in
        for frame in 0..<frames {
          for channel in 0..<channels {
            let value = Float(next + frame) * Float(channel + 1) * (channel.isMultiple(of: 2) ? 1 : -1)
            chunk[frame * channels + channel] = silent ? 0 : value
          }
        }
        next += frames
      }
    }
  }

  // Renders `frames` of the source for `channels` offline, a plane a channel.
  private static func render(channels: Int, frames: Int, silent: Bool = false) throws -> [[Float]] {
    let format = try #require(
      AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: AVAudioChannelCount(channels))
    )
    let feed = SoundFeed(channels: channels, pull: numbering(channels: channels, silent: silent))
    let source = SoundSpeaker.speakerSource(format, playing: feed)
    let engine = AVAudioEngine()
    engine.attach(source)
    engine.connect(source, to: engine.mainMixerNode, format: format)
    try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: AVAudioFrameCount(frames))
    try engine.start()
    defer { engine.stop() }
    let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frames)))
    #expect(try engine.renderOffline(AVAudioFrameCount(frames), to: buffer) == .success)
    #expect(Int(buffer.frameLength) == frames)
    let planes = try #require(buffer.floatChannelData)
    let channelIndices = 0..<channels
    let frameIndices = 0..<frames
    return channelIndices.map { channel in
      frameIndices.map { planes[channel][$0] }
    }
  }

  // The first `frames` counting numbers, each times `scale`, as the feed hands them over.
  private static func ramp(_ frames: Int, by scale: Float = 1) -> [Float] {
    let numbers = 1...frames
    return numbers.map { scale * Float($0) }
  }

  @Test("a mono speaker plays each frame the feed hands it once, in order")
  func mono() throws {
    let planes = try Self.render(channels: 1, frames: 480)
    #expect(planes == [Self.ramp(480)])
  }

  @Test("a stereo speaker plays the left channel on its first plane and the right on its second")
  func stereo() throws {
    let planes = try Self.render(channels: 2, frames: 480)
    #expect(planes[0] == Self.ramp(480))
    #expect(planes[1] == Self.ramp(480, by: -2))
  }

  @Test("a speaker asking for more than one pull holds gets every frame, stretch after stretch")
  func inStretches() throws {
    let frames = SoundFeed.mostFrames + 904
    let planes = try Self.render(channels: 2, frames: frames)
    #expect(planes[0] == Self.ramp(frames))
    #expect(planes[1] == Self.ramp(frames, by: -2))
  }

  @Test("silence from the feed plays as silence")
  func silence() throws {
    let planes = try Self.render(channels: 2, frames: 480, silent: true)
    #expect(planes.allSatisfy { $0.allSatisfy { $0 == 0 } })
    #expect(planes.map(\.count) == [480, 480])
  }

  @Test("the first channel of a buffer of planes is read back in order, and a buffer of another kind gives none")
  func firstChannel() throws {
    let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 2))
    let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 8))
    buffer.frameLength = 5
    let planes = try #require(buffer.floatChannelData)
    for frame in 0..<5 {
      planes[0][frame] = Float(frame)
      planes[1][frame] = -Float(frame)
    }
    #expect(SoundSpeaker.firstChannel(of: buffer) == [0, 1, 2, 3, 4])
    let interleaved = try #require(
      AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 48_000, channels: 2, interleaved: true)
    )
    let other = try #require(AVAudioPCMBuffer(pcmFormat: interleaved, frameCapacity: 8))
    other.frameLength = 5
    #expect(SoundSpeaker.firstChannel(of: other).isEmpty)
  }
}
