import Synchronization
import Testing

@testable import EchoViewer

/// The speaker's feed: any number of frames at a time, straight from the playout, in order, keeping nothing back.
struct SoundFeedTests {
  // A pull that numbers its frames on from the last, the right channel the negative of the left, and how many it
  // numbered so far.
  private static func numbering() -> (pull: SoundOutput.Pull, pulled: @Sendable () -> Int) {
    let next = Mutex(0)
    let pull: SoundOutput.Pull = { chunk, frames in
      next.withLock { next in
        for frame in 0..<frames {
          chunk[frame * 2] = Float(next + frame)
          chunk[frame * 2 + 1] = -Float(next + frame)
        }
        next += frames
      }
    }
    return (pull, { next.withLock { $0 } })
  }

  @Test("a speaker asking for changing numbers of frames gets each frame of both channels once, in order")
  func inOrder() {
    let (pull, pulled) = Self.numbering()
    let feed = SoundFeed(channels: 2, pull: pull)
    var left: [Float] = []
    var right: [Float] = []
    for asked in [1_024, 480, 7, 2_048, 1_024] {
      feed.render(asked) { samples, _, frames in
        left += stride(from: 0, to: frames * 2, by: 2)
          .map { samples[$0] }
        right += stride(from: 1, to: frames * 2, by: 2)
          .map { samples[$0] }
      }
    }
    let frames = 0..<4_583
    #expect(left == frames.map(Float.init))
    #expect(right == frames.map { -Float($0) })
    // Only what was asked for was pulled, so nothing is held back for later.
    #expect(pulled() == 4_583)
  }

  @Test("a speaker asking for more than one pull holds gets it all, in stretches that follow on")
  func stretches() {
    let (pull, _) = Self.numbering()
    let feed = SoundFeed(channels: 2, pull: pull)
    var starts: [Int] = []
    var left: [Float] = []
    feed.render(SoundFeed.mostFrames + 100) { samples, from, frames in
      starts.append(from)
      left += stride(from: 0, to: frames * 2, by: 2)
        .map { samples[$0] }
    }
    let frames = 0..<(SoundFeed.mostFrames + 100)
    #expect(starts == [0, SoundFeed.mostFrames])
    #expect(left == frames.map(Float.init))
  }
}
