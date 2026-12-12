import EchoLink
import EchoTestSupport
import EchoWire
import Synchronization
import Testing

@testable import EchoHost
@testable import EchoViewer

/// How a held key repeats, between a viewer and a shared Mac in one process, through the in-memory link.
struct HeldKeyTests {
  private let seal = TestSeal.make()

  @Test(
    "the viewer hears the shared Mac's pace at the start and once changed, its repeats arrive as downs, and a drop lets go"
  )
  func paceReachesTheViewer() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("viewer"), host: KeyHash.sample("host"))
    let quick = try #require(KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000))
    let there = Mutex(quick)
    let heard = Recorder<KeyRepeatPace>()
    let posted = Recorder<InputMessage>()
    let finished = Recorder<Bool>()
    let (frames, output) = AsyncStream<EncodedFrame>.makeStream()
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
        output.finish()
        notify.finish()
      },
      frames: frames,
      notices: notices,
      displayChanges: AsyncStream { $0.finish() }
    )
    let (locks, report) = AsyncStream<Bool>.makeStream()
    var posting = Posting(
      post: { posted.record($0) },
      show: { _ in },
      mayControl: { true },
      point: { _, _ in nil },
      drop: { _, _ in false },
      copied: { _ in nil },
      again: {},
      copy: { _ in false },
      drags: .still,
      locks: locks,
      finish: {
        finished.record(true)
        report.finish()
      }
    )
    posting.keyRepeat = { there.withLock { $0 } }
    let session = ViewerSession(
      identity: Identity.sample("Home"),
      name: "Home",
      store: PairedMacsStore(keeping: .unsaved(), seal: seal),
      clock: ManualClock(),
      copied: { _ in },
      keyRepeat: { heard.record($0) },
      awake: .activities,
      report: { _ in },
      dial: { _, _, _, _, _ async throws(LinkError) in throw .closed }
    )
    async let shared: Void? = try? HostSession.run(
      host,
      capturing: capturing,
      posting: posting,
      mayControl: true,
      pause: ManualClock.never,
      ended: AsyncStream { _ in },
      told: { _ in }
    )
    async let watching: Link?? = try? session.run(viewer, name: "work")
    await eventually { heard.all == [quick] }
    there.withLock { $0 = .off }
    let delete = try #require(Key(code: 51, down: true, modifiers: []))
    session.send(.key(delete))
    await eventually { heard.all == [quick, .off] }
    // The viewer's repeats reach the shared Mac as more downs of the key held, which it marks as repeats.
    session.sendRepeat(delete)
    session.sendRepeat(delete)
    await eventually { posted.all.count == 3 }
    #expect(posted.all.allSatisfy { Self.isDown(delete.code, $0) })
    // The link dropping lets go of the key held there.
    close()
    _ = await shared
    _ = await watching
    #expect(finished.all == [true])
  }

  private static func isDown(_ code: UInt16, _ message: InputMessage) -> Bool {
    guard case .key(let key) = message else {
      return false
    }
    return key.code == code && key.down
  }
}
