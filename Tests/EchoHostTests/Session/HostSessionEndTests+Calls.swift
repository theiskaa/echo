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
    let pictureFinished: Bool
    let retired: Int
  }

  // Runs a session on `host` until `ending` ends it, and says what it did by the time it returned.
  private static func calls(
    _ host: Link,
    ending: (AsyncStream<Closing>.Continuation, Task<Void, Never>) async -> Void
  ) async -> Calls {
    let hands = FakeHands()
    let screen = FakeScreen()
    let retired = Mutex(0)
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
    }
    await ending(end, session)
    await session.value
    let cuts = hands.cuts.withLock { $0 }
    return Calls(
      finishing: hands.finishing.withLock { $0 },
      cuts: cuts.count,
      cutBeforeFinishing: cuts.finishingAtFirst == 0,
      pictureFinished: screen.finished.withLock { $0 },
      retired: retired.withLock { $0 }
    )
  }

  @Test("a session the viewer ended cuts its input, lets go once, and leaves its picture for the viewer's return")
  func remoteEndCalls() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let calls = await Self.calls(host) { _, _ in
      _ = try? await SessionFixture.next(on: viewer) { if case .displays = $0 { true } else { nil } }
      close()
    }
    #expect(calls == Calls(finishing: 1, cuts: 1, cutBeforeFinishing: true, pictureFinished: false, retired: 1))
  }

  @Test("a session cancelled cuts its input, lets go once, and leaves its picture for the viewer's return")
  func cancelledCalls() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let calls = await Self.calls(host) { _, session in
      _ = try? await SessionFixture.next(on: viewer) { if case .displays = $0 { true } else { nil } }
      session.cancel()
    }
    close()
    #expect(calls == Calls(finishing: 1, cuts: 1, cutBeforeFinishing: true, pictureFinished: false, retired: 1))
  }

  @Test("a session ended from here cuts its input and lets go once, before its goodbye, and stops its picture")
  func goodbyeCalls() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let calls = await Self.calls(host) { end, _ in
      _ = try? await SessionFixture.next(on: viewer) { if case .displays = $0 { true } else { nil } }
      end.yield(.goodbye)
      _ = try? await SessionFixture.next(on: viewer) { if case .notice(.ended) = $0 { true } else { nil } }
      close()
    }
    #expect(calls == Calls(finishing: 1, cuts: 1, cutBeforeFinishing: true, pictureFinished: true, retired: 0))
  }

  @Test("a session handed over cuts its input and lets go once, and keeps its picture for the next session")
  func handOverCalls() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let calls = await Self.calls(host) { end, _ in
      _ = try? await SessionFixture.next(on: viewer) { if case .displays = $0 { true } else { nil } }
      end.yield(.handOver)
      _ = try? await SessionFixture.next(on: viewer) { if case .notice(.ended) = $0 { true } else { nil } }
      close()
    }
    #expect(calls == Calls(finishing: 1, cuts: 1, cutBeforeFinishing: true, pictureFinished: false, retired: 1))
  }

  @Test("a session ended from here on a link that never takes the goodbye still lets go and stops its picture")
  func blockedGoodbyeCalls() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fault = LinkFault()
    let calls = await Self.calls(host.held(by: fault)) { end, _ in
      _ = try? await SessionFixture.next(on: viewer) { if case .displays = $0 { true } else { nil } }
      fault.hold()
      end.yield(.goodbye)
      close()
      fault.release()
    }
    #expect(calls == Calls(finishing: 1, cuts: 1, cutBeforeFinishing: true, pictureFinished: true, retired: 0))
  }
}
