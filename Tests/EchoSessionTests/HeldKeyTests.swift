import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Synchronization
import Testing

@testable import EchoFront
@testable import EchoHost
@testable import EchoViewer

/// How a held key repeats, between a viewer and a shared Mac in one process, through the in-memory link.
@MainActor
struct HeldKeyTests {
  private let seal = TestSeal.make()

  @Test(
    "a key held repeats at the pace the shared Mac said, each repeat posted there as one, and a drop lets go last",
    .timeLimit(.minutes(1))
  )
  func paceReachesTheViewer() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("viewer"), host: KeyHash.sample("host"))
    let quick = try #require(KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000))
    let there = Mutex(quick)
    let heard = Recorder<KeyRepeatPace>()
    // What the shared Mac posted, with its finish, the let go of everything held there, as nil.
    let posted = Recorder<InputMessage?>()
    let frames = FrameQueue<EncodedFrame>(startsAfresh: { _ in false })
    let (notices, notify) = AsyncStream<Notice>.makeStream()
    let capturing = Capturing(
      displays: { Displays(firstOf: []) },
      start: { StreamStarted(generation: 1, display: $0.display, width: $0.width, height: $0.height) },
      acknowledged: { _, _ in },
      probed: { _, _, _ in },
      dropped: { _ in },
      blocked: { _ in },
      sideSent: { _, _ in },
      keyFrame: { _ in },
      finish: {
        frames.finish()
        notify.finish()
      },
      frames: frames,
      notices: notices,
      displayChanges: AsyncStream { $0.finish() }
    )
    let (locks, report) = AsyncStream<LockNotice>.makeStream()
    let ends = Recorder<String>()
    var posting = Posting(
      post: { posted.record($0) },
      show: { _ in },
      mayControl: { true },
      point: { _, _ in nil },
      drop: { _, _ in false },
      copied: { nil },
      again: {},
      copy: { _, _ in false },
      drags: .still,
      locks: locks,
      finish: {
        posted.record(nil)
        ends.record("finish")
        report.finish()
      }
    )
    posting.keyRepeat = { there.withLock { $0 } }
    // Cutting what waits to be posted is first as the session ends, before anything it waits for.
    posting.cut = { ends.record("cut") }
    let session = ViewerSession(
      identity: Identity.sample("Home"),
      name: "Home",
      device: .mac,
      store: PairedMacsStore(keeping: .unsaved(), seal: seal),
      clock: ManualClock(),
      copied: { _ in },
      keyRepeat: { heard.record($0) },
      dial: { _, _, _, _, _ async throws(LinkError) in throw .closed },
      awake: .activities,
      report: { _ in }
    )
    // Welcomed again once let in, as a shared Mac of this build is, so the viewer asks how keys repeat there.
    try await host.welcomeAgain(as: "work")
    async let shared: Void? = try? HostSession.run(
      host,
      capturing: capturing,
      posting: posting,
      mayControl: true,
      pause: ManualClock.never,
      ended: AsyncStream { _ in },
      told: { _ in }
    )
    async let watching: Void? = try? session.run(viewer, name: "work")
    let clock = ManualClock()
    let repeater = KeyRepeater(clock: clock)
    repeater.send = { session.sendRepeat($0) }
    await eventually { heard.all == [quick] }
    // The repeater takes the pace the viewer heard, as a front end's does.
    repeater.pace = try #require(heard.all.last)
    let delete = try #require(Key(code: 51, down: true, modifiers: []))
    session.send(.key(delete))
    repeater.note(delete)
    await eventually { posted.all.count == 1 }
    // The first repeat after the delay, the next after the interval, each reaching the shared Mac before the clock
    // moves on.
    for (step, count) in [(Duration.milliseconds(225), 2), (.milliseconds(30), 3)] {
      await eventually { clock.sleeping == 1 }
      clock.advance(by: step)
      await eventually { posted.all.count == count }
    }
    var state = InputState()
    let marked = posted.all.compactMap(\.self)
      .map { state.note($0) }
    #expect(marked == [false, true, true])
    // The key's up stops the repeats.
    let up = try #require(Key(code: 51, down: false, modifiers: []))
    session.send(.key(up))
    repeater.note(up)
    await eventually { posted.all.count == 4 }
    await eventually { clock.sleeping == 0 }
    clock.advance(by: .seconds(1))
    // The pace changed there is heard at the next key down, and off, nothing repeats.
    there.withLock { $0 = .off }
    session.send(.key(delete))
    repeater.note(delete)
    await eventually { heard.all == [quick, .off] }
    repeater.pace = try #require(heard.all.last)
    await eventually { clock.sleeping == 0 }
    clock.advance(by: .seconds(1))
    await eventually { posted.all.count == 5 }
    // The link dropping lets go of the key held there, after everything posted.
    close()
    _ = await shared
    _ = await watching
    #expect(posted.all.count == 6)
    #expect(posted.all.last == .some(nil))
    #expect(ends.all == ["cut", "finish"])
    repeater.stop()
  }
}
