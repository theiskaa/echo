import Synchronization
import Testing

@testable import EchoViewer

/// The speaker's feed: any number of frames at a time, from the playout's chunks of 10 ms, in order.
struct SoundFeedTests {
  @Test("a speaker asking for 1,024 frames at a time gets every chunk's frames in order, none twice or skipped")
  func inOrder() {
    // Each chunk numbers its frames on from the last, in both channels.
    let next = Mutex(0)
    let feed = SoundFeed(channels: 2) { chunk in
      next.withLock { next in
        for frame in 0..<(chunk.count / 2) {
          chunk[frame * 2] = Float(next + frame)
          chunk[frame * 2 + 1] = Float(next + frame)
        }
        next += chunk.count / 2
      }
    }
    var heard: [Float] = []
    for _ in 0..<5 {
      feed.render(1_024) { samples in
        heard += stride(from: 0, to: 2_048, by: 2)
          .map { samples[$0] }
      }
    }
    let frames = 0..<5_120
    #expect(heard == frames.map(Float.init))
    // As few chunks as cover what was asked: 5,120 frames are 11 of 480.
    #expect(next.withLock { $0 } == 11 * 480)
  }

  @Test("a speaker asking for more than it was made for still gets it all")
  func grows() {
    let feed = SoundFeed(channels: 1) { chunk in
      for index in chunk.indices {
        chunk[index] = 1
      }
    }
    var count = 0
    feed.render(SoundFeed.mostFrames + 100) { samples in
      count =
        samples.prefix(SoundFeed.mostFrames + 100)
        .filter { $0 == 1 }
        .count
    }
    #expect(count == SoundFeed.mostFrames + 100)
  }
}
