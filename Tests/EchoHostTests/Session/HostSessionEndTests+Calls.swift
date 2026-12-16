import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Synchronization
import Testing

@testable import EchoHost

extension HostSessionEndTests {
  // What a session did with its hands and its picture by the time it returned.
  private struct Calls: Equatable {
    let finishing: Int
    let cuts: Int
    let cutBeforeFinishing: Bool
    let cleanups: Int
    let pictureFinished: Bool
    let retired: Int
  }

  // A session running for a test, and what the test may look at while it runs.
  private struct Running {
    let end: AsyncStream<Closing>.Continuation
    let session: Task<Void, Never>
    let hands: FakeHands
    let screen: FakeScreen
    let returned: Ending
  }

  // Runs a session on `host` until `ending` ends it, and says what it did by the time it returned.
  private static func calls(
    _ host: Link,
    hands: FakeHands = FakeHands(),
    ending: (Running) async -> Void
  ) async -> Calls {
    let screen = FakeScreen()
    let retired = Mutex(0)
    let returned = Ending()
    let (ended, end) = AsyncStream<Closing>.makeStream()
    // Unstructured: the test cancels the session itself, as its owner would.
    let session = Task {
      _ = try? await HostSession.run(
        host,
        capturing: screen.capturing,
        posting: hands.posting,
        mayControl: true,
        pause: ManualClock.never,
        ended: ended,
        told: { _ in },
        retire: { _ in retired.withLock { $0 += 1 } }
      )
      returned.finish()
    }
    await ending(Running(end: end, session: session, hands: hands, screen: screen, returned: returned))
    await session.value
    let cuts = hands.cuts.withLock { $0 }
    return Calls(
      finishing: hands.finishing.withLock { $0 },
      cuts: cuts.count,
      cutBeforeFinishing: cuts.finishingAtFirst == 0,
      cleanups: hands.cleanups.withLock { $0 },
      pictureFinished: screen.finished.withLock { $0 },
      retired: retired.withLock { $0 }
    )
  }

  // The session's displays reached the viewer: every lane runs.
  private static func described(_ viewer: Link) async {
    _ = try? await SessionFixture.next(on: viewer) { if case .displays = $0 { true } else { nil } }
  }

  @Test("a session the viewer ended cuts its input, lets go once, and leaves its picture for the viewer's return")
  func remoteEndCalls() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let calls = await Self.calls(host) { _ in
      await Self.described(viewer)
      close()
    }
    let expected = Calls(
      finishing: 1,
      cuts: 1,
      cutBeforeFinishing: true,
      cleanups: 1,
      pictureFinished: false,
      retired: 1
    )
    #expect(calls == expected)
  }

  @Test("a session cancelled cuts its input, lets go once, and leaves its picture for the viewer's return")
  func cancelledCalls() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let calls = await Self.calls(host) { running in
      await Self.described(viewer)
      running.session.cancel()
    }
    close()
    let expected = Calls(
      finishing: 1,
      cuts: 1,
      cutBeforeFinishing: true,
      cleanups: 1,
      pictureFinished: false,
      retired: 1
    )
    #expect(calls == expected)
  }

  @Test("a session ended from here cuts its input and lets go once, before its goodbye, and stops its picture")
  func goodbyeCalls() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let calls = await Self.calls(host) { running in
      await Self.described(viewer)
      running.end.yield(.goodbye)
      _ = try? await SessionFixture.next(on: viewer) { if case .notice(.ended) = $0 { true } else { nil } }
      #expect(running.hands.finishing.withLock { $0 } == 1)
      close()
    }
    let expected = Calls(
      finishing: 1,
      cuts: 1,
      cutBeforeFinishing: true,
      cleanups: 1,
      pictureFinished: true,
      retired: 0
    )
    #expect(calls == expected)
  }

  @Test("a session handed over cuts its input and lets go once, and keeps its picture for the next session")
  func handOverCalls() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let calls = await Self.calls(host) { running in
      await Self.described(viewer)
      running.end.yield(.handOver)
      _ = try? await SessionFixture.next(on: viewer) { if case .notice(.ended) = $0 { true } else { nil } }
      close()
    }
    let expected = Calls(
      finishing: 1,
      cuts: 1,
      cutBeforeFinishing: true,
      cleanups: 1,
      pictureFinished: false,
      retired: 1
    )
    #expect(calls == expected)
  }

  @Test(
    "a session ended from here on a link that never takes the goodbye lets go and stops its picture while it waits"
  )
  func blockedGoodbyeCalls() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fault = LinkFault()
    let calls = await Self.calls(host.held(by: fault)) { running in
      await Self.described(viewer)
      fault.hold()
      running.end.yield(.goodbye)
      await eventually { running.hands.finishing.withLock { $0 } == 1 && running.screen.finished.withLock { $0 } }
      // The goodbye is still on its way: the session waits on it, and the hands aren't cleaned up yet.
      await settle()
      #expect(!running.returned.hasEnded)
      #expect(running.hands.cleanups.withLock { $0 } == 0)
      close()
      fault.release()
    }
    let expected = Calls(
      finishing: 1,
      cuts: 1,
      cutBeforeFinishing: true,
      cleanups: 1,
      pictureFinished: true,
      retired: 0
    )
    #expect(calls == expected)
  }

  @Test("a session ended from here as the viewer leaves too cuts its input once, lets go once and cleans up once")
  func concurrentEndCalls() async throws {
    for _ in 0..<20 {
      let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
      let calls = await Self.calls(host) { running in
        await Self.described(viewer)
        running.end.yield(.goodbye)
        close()
      }
      #expect(calls.finishing == 1)
      #expect(calls.cuts == 1)
      #expect(calls.cleanups == 1)
      #expect(calls.cutBeforeFinishing)
    }
  }

  @Test("a follow of the focus still on its way as the session ends from here leaves nothing watching the focus")
  func lateFollowCleaned() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    hands.holdFollows()
    let calls = await Self.calls(host, hands: hands) { running in
      try? await viewer.control.send(.viewport(Viewport(display: 1, width: 1000, height: 500)))
      _ = try? await SessionFixture.next(on: viewer) { if case .streamStarted = $0 { true } else { nil } }
      try? await viewer.control.send(.focusWanted(FocusWanted(true)))
      await settle()
      running.end.yield(.goodbye)
      await eventually { hands.finishing.withLock { $0 } == 1 }
      // The follow lands after every key was let go, as one on its way to the main actor would.
      hands.letFollow()
      await eventually { hands.following.withLock { $0 } == [1] }
      close()
    }
    #expect(hands.following.withLock { $0 } == [1])
    #expect(calls.cleanups == 1)
    #expect(!hands.watchesFocus.withLock { $0 })
  }
}
