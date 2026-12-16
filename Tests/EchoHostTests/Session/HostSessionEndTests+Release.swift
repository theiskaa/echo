import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Synchronization
import Testing

@testable import EchoHost

extension HostSessionEndTests {
  @Test("as the session's tasks end, the input is shut before its queue is cut, and no transfer counts it a stop")
  func shutAtCut() {
    let (_, host, _) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    let session = Self.made(host, hands: hands, after: nil)
    let wires = HostSession.Wires(gate: InputGate(true))
    let shutAtCut = Mutex<Bool?>(nil)
    hands.cutting.withLock { $0 = { shutAtCut.withLock { $0 = wires.gate.admit { true } == nil } } }
    session.stopTaking(wires)
    #expect(hands.cuts.withLock { $0.count } == 1)
    #expect(shutAtCut.withLock { $0 } == true)
    #expect(wires.gate.admit { true } == nil)
    #expect(wires.gate.stops == 0)
    #expect(wires.gate.phase == .closed)
  }

  @Test("a session starts knowing the lock as posting knows it, before the lock watch tells it, so nothing is taken up")
  func startsLocked() {
    let (_, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    hands.lock(true)
    let session = Self.made(host, hands: hands, after: {})
    let gate = session.startingGate()
    #expect(gate.isLocked)
    #expect(!gate.allows(.resumes) && gate.phase == .waiting)
    close()
  }

  @Test("a lock notice older than the lock the session started from is dropped, so the screen never reads unlocked")
  func olderNoticeDropped() async {
    let (_, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    // Told before the session reads the lock, so both are still queued once it started from the second.
    hands.lock(false)
    hands.lock(true)
    let session = Self.made(host, hands: hands, after: nil)
    let wires = HostSession.Wires(gate: session.startingGate())
    #expect(wires.gate.isLocked)
    await withTaskGroup(of: Void.self) { group in
      group.addTask {
        await session.locks(wires)
      }
      hands.lock(false)
      await eventually { !wires.gate.isLocked }
      group.cancelAll()
    }
    // The older unlock taken up would have unlocked, then the lock after it stopped input once more.
    #expect(wires.gate.stops == 0)
    close()
  }

  @Test("a session cancelled while the one it replaced still holds on never opens its input")
  func cancelledWhileWaiting() async {
    let (_, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    let before = Ending()
    let session = Self.made(host, hands: hands) { await before.wait() }
    let wires = HostSession.Wires(gate: InputGate(true, waiting: true))
    // Unstructured: the test cancels the session as its parent task would be.
    let running = Task { try? await session.run(wires) }
    running.cancel()
    await running.value
    #expect(wires.gate.phase != .open)
    #expect(!before.hasEnded)
    close()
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

  // A session on `host` posting through `hands`, which waits for `after` before it posts, when given.
  private static func made(
    _ host: Link,
    hands: FakeHands,
    after: (@Sendable () async -> Void)?
  ) -> HostSession {
    HostSession(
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
        after: after,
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
  }
}
