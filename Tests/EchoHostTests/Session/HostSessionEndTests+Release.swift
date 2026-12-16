import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost

extension HostSessionEndTests {
  @Test("as the session's tasks end, the input is shut as its queue is cut, so no key read late is posted")
  func shutAtCut() {
    let (_, host, _) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    let session = HostSession(
      link: host,
      capturing: FakeScreen().capturing,
      posting: hands.posting,
      sounding: .none,
      mayControl: true,
      waits: HostSession.Waits(
        pause: ManualClock.never,
        pace: ManualClock.never,
        quiet: ManualClock.never,
        elapsed: { .zero },
        drag: ManualClock.never
      ),
      ties: HostSession.Ties(
        ended: AsyncStream { _ in },
        after: nil,
        retire: { _ in },
        told: { _ in },
        arrived: { _, _ in },
        sent: { _, _ in },
        routes: nil,
        tailnetMacs: nil,
        soundGrant: SoundGrant(leave: true)
      ),
      files: HostSession.Files(
        landing: .refusing,
        drops: HeldTransfers(pause: ManualClock.never, discard: { $0.discard() }),
        fetches: HeldTransfers(pause: ManualClock.never),
        source: .disk
      )
    )
    let wires = HostSession.Wires(gate: InputGate(true))
    session.stopTaking(wires)
    #expect(hands.cuts.withLock { $0.count } == 1)
    #expect(wires.gate.admit { true } == nil)
  }

  @Test("a session the viewer left lets go of every key held while its sound is still stopping")
  func releasedBeforeSoundStops() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    let (held, letStop) = AsyncStream<Void>.makeStream()
    sound.stopping.withLock {
      $0 = {
        for await _ in held {
          break
        }
      }
    }
    hands.lock(false)
    let returned = Ending()
    // Unstructured: the test looks at the session while it is still ending.
    let session = Task {
      await SessionFixture.run(host, hands: hands, sounding: sound.sounding)
      returned.finish()
    }
    try await SoundViewer.listen(1, epoch: 1, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .listening))
    close()
    await eventually { sound.counts.withLock { $0.stopped } == 1 }
    await eventually { hands.finishing.withLock { $0 } == 1 }
    #expect(hands.finishing.withLock { $0 } == 1)
    #expect(!returned.hasEnded)
    letStop.yield()
    await session.value
    #expect(hands.cleanups.withLock { $0 } == 1)
  }
}
