import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

// Stop Sound landing while the owner waits on a setup it already took up: the press is still told it stopped.
extension HostSessionSoundLeaveTests {
  @Test("Stop Sound while the owner opens the channel for an ask it took up stops the press, and nothing restarts")
  func stopWhileOpening() async throws {
    let (viewer, plain, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    // The second open, for the ask a change of network makes, waits until the test lets it go.
    let (reached, reach) = AsyncStream<Void>.makeStream()
    let (held, letGo) = AsyncStream<Void>.makeStream()
    let opens = Mutex(0)
    let host = plain.openingDatagrams {
      guard
        opens.withLock({
          $0 += 1
          return $0
        }) == 2
      else {
        return
      }
      reach.yield()
      for await _ in held {
        break
      }
    }
    let grant = SoundGrant(leave: true)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding, soundGrant: grant)
    defer { letGo.finish() }
    try await SoundViewer.listen(1, epoch: 1, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .listening))
    try await SoundViewer.want(2, .cellular, on: viewer)
    for await _ in reached {
      break
    }
    grant.stop()
    try await SoundViewer.want(3, .poorPath, on: viewer)
    #expect(try await SessionFixture.answered(probe: 7, on: viewer))
    letGo.finish()
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 3, answer: .stopped))
    // The owner answers asks in turn: the mute answered, nothing was set up after the stop.
    try await SoundViewer.want(4, nil, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 4, answer: .off))
    #expect(sound.counts.withLock { $0.started } == 1)
    close()
    _ = await session
  }
}
