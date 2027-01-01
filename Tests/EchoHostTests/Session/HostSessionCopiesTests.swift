import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

// What is copied here while an iPhone or iPad holds this Mac, which goes as it is made as well as at the let go.
@Suite(.timeLimit(.minutes(1)))
struct HostSessionCopiesTests {
  private static let keys = SessionFixture.keys
  private static let files = FileTree([
    "/d": .folder, "/d/report.pdf": .file(Data("%PDF".utf8), runs: false),
  ])

  // A session for a viewer of this kind, its clipboard read through `hands`, run while `body` plays the viewer on its
  // clock.
  private static func session(
    _ device: ViewerKind,
    hands: FakeHands = FakeHands(),
    mayControl: Bool = true,
    after: (@Sendable () async -> Void)? = nil,
    files: FileSource = files.source,
    _ body: (Link, ManualClock) async throws -> Void
  ) async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let clock = ManualClock()
    async let session: Void? = try? HostSession.run(
      host,
      posting: hands.posting,
      controlGrant: Grant(mayControl),
      pause: { try await clock.sleep(for: $0) },
      files: files,
      after: after,
      device: device
    )
    try await body(viewer, clock)
    close()
    _ = await session
  }

  // The viewer takes hold of this Mac: a key goes, and is posted.
  private static func hold(_ viewer: Link, _ hands: FakeHands) async throws {
    let before = hands.posted.withLock { $0.count }
    try await viewer.input.send(SessionFixture.fresh(try #require(Key(code: 1, down: true, modifiers: []))))
    await eventually { hands.posted.withLock { $0.count } > before }
  }

  // A copy made here: the clipboard's count moves on, and it holds this copy alone.
  private static func copy(_ copy: ClipboardCopy, on hands: FakeHands) {
    hands.copies.withLock { $0 = [copy] }
    hands.clipboardCount.withLock { $0 += 1 }
  }

  // Lets the session look at the clipboard's count `times` times, each once it waits for the next look, and waits for
  // the last look to be over.
  private static func look(_ clock: ManualClock, times: Int = 2) async {
    for _ in 0..<times {
      await clock.until(asleep: CopyWatch.every)
      clock.advance(by: CopyWatch.every)
    }
    await clock.until(asleep: CopyWatch.every)
  }

  // The first message about a copy the viewer hears.
  private static func nextCopy(on viewer: Link) async throws -> ControlMessage {
    while true {
      let message = try await viewer.control.receive()
      switch message {
      case .clipboard, .filesOffered:
        return message
      default:
        continue
      }
    }
  }

  @Test("text copied here while an iPhone holds this Mac goes to it as it is made, with no let go")
  func textAsMade() async throws {
    let hands = FakeHands()
    let text = try #require(ClipboardText("copied on the Mac"))
    try await Self.session(.iPhone, hands: hands) { viewer, clock in
      try await Self.hold(viewer, hands)
      Self.copy(.text(text), on: hands)
      await Self.look(clock)
      #expect(try await Self.nextCopy(on: viewer) == .clipboard(text))
    }
  }

  @Test("files copied while an iPad holds this Mac are offered as they are made, with no let go")
  func filesAsMade() async throws {
    let hands = FakeHands()
    try await Self.session(.iPad, hands: hands) { viewer, clock in
      try await Self.hold(viewer, hands)
      Self.copy(.files([URL(filePath: "/d/report.pdf")]), on: hands)
      await Self.look(clock)
      guard case .filesOffered(let offered) = try await Self.nextCopy(on: viewer) else {
        Issue.record("the files weren't offered as they were made")
        return
      }
      #expect(offered.purpose == .pastedFiles && offered.name == "report.pdf")
    }
  }

  @Test("nothing copied here is looked at while an iPhone only watches, nor once it gave control back")
  func watchingLooksAtNothing() async throws {
    let hands = FakeHands()
    try await Self.session(.iPhone, hands: hands) { viewer, clock in
      Self.copy(.text(try #require(ClipboardText("made while watched"))), on: hands)
      clock.advance(by: .seconds(1))
      #expect(hands.looks.withLock { $0 } == 0)
      try await Self.hold(viewer, hands)
      try await viewer.input.send(.letGo(LetGo()))
      // The let go reads the copy waiting, as it does for any viewer. Reads go in turn, so it is the first: none came
      // while the iPhone watched.
      #expect(try await Self.nextCopy(on: viewer) == .clipboard(try #require(ClipboardText("made while watched"))))
      #expect(hands.looks.withLock { $0 } == 1)
      let after = try #require(ClipboardText("made after giving back"))
      Self.copy(.text(after), on: hands)
      clock.advance(by: .seconds(1))
      #expect(hands.looks.withLock { $0 } == 1)
      // The next let go is the next read: none came since control was given back.
      try await Self.hold(viewer, hands)
      try await viewer.input.send(.letGo(LetGo()))
      #expect(try await Self.nextCopy(on: viewer) == .clipboard(after))
      #expect(hands.looks.withLock { $0 } == 2)
    }
  }

  @Test("nothing copied here is looked at while the screen is locked, and the copy goes once it is unlocked")
  func lockedLooksAtNothing() async throws {
    let hands = FakeHands()
    let text = try #require(ClipboardText("made across the lock"))
    try await Self.session(.iPhone, hands: hands) { viewer, clock in
      try await Self.hold(viewer, hands)
      hands.lock(true)
      try await Self.notice(.locked, on: viewer)
      Self.copy(.text(text), on: hands)
      await Self.look(clock, times: 3)
      #expect(hands.looks.withLock { $0 } == 0)
      hands.lock(false)
      try await Self.notice(.unlocked, on: viewer)
      await Self.look(clock)
      // Reads go in turn, so this is the first: none came while the screen was locked.
      #expect(try await Self.nextCopy(on: viewer) == .clipboard(text))
      #expect(hands.looks.withLock { $0 } == 1)
    }
  }

  @Test("a Mac viewer gets what was copied here only as it lets go")
  func macWaitsForLetGo() async throws {
    let hands = FakeHands()
    let text = try #require(ClipboardText("for the Mac"))
    try await Self.session(.mac, hands: hands) { viewer, clock in
      try await Self.hold(viewer, hands)
      Self.copy(.text(text), on: hands)
      for _ in 0..<3 {
        clock.advance(by: CopyWatch.every)
        await settle()
      }
      #expect(hands.looks.withLock { $0 } == 0)
      try await viewer.input.send(.letGo(LetGo()))
      #expect(try await Self.nextCopy(on: viewer) == .clipboard(text))
    }
  }

  @Test("copies made in quick succession are read once the clipboard stands still, and only the newest goes")
  func quickCopiesNewestOnly() async throws {
    let hands = FakeHands()
    let newest = try #require(ClipboardText("third"))
    try await Self.session(.iPhone, hands: hands) { viewer, clock in
      try await Self.hold(viewer, hands)
      for text in ["first", "second"] {
        Self.copy(.text(try #require(ClipboardText(text))), on: hands)
        await Self.look(clock, times: 1)
      }
      Self.copy(.text(newest), on: hands)
      await Self.look(clock, times: 1)
      #expect(hands.looks.withLock { $0 } == 0)
      await Self.look(clock, times: 1)
      #expect(try await Self.nextCopy(on: viewer) == .clipboard(newest))
      #expect(hands.looks.withLock { $0 } == 1)
    }
  }

  @Test("a copy marked concealed never goes as it is made, and the next copy does")
  func concealedNeverGoes() async throws {
    let own = await OwnPasteboard()
    let hands = FakeHands()
    hands.reads.withLock { $0 = (count: { await own.count() }, copied: { await own.copied() }) }
    try await Self.session(.iPhone, hands: hands) { viewer, clock in
      try await Self.hold(viewer, hands)
      await own.copy("hunter2", concealed: true)
      await Self.look(clock)
      await eventually { hands.looks.withLock { $0 } == 1 }
      await own.copy("plain")
      await Self.look(clock)
      #expect(try await Self.nextCopy(on: viewer) == .clipboard(try #require(ClipboardText("plain"))))
    }
  }

  @Test("a copy posting saw the screen lock across never goes as it is made, though the gate heard of no lock yet")
  func lockPostingSawFirst() async throws {
    let hands = FakeHands()
    let text = try #require(ClipboardText("made as the screen locked"))
    try await Self.session(.iPhone, hands: hands) { viewer, clock in
      try await Self.hold(viewer, hands)
      hands.lockState.withLock { $0 = (locked: true, locks: 1) }
      Self.copy(.text(text), on: hands)
      await Self.look(clock, times: 3)
      #expect(hands.looks.withLock { $0 } == 0)
      hands.lockState.withLock { $0 = (locked: false, locks: 1) }
      await Self.look(clock)
      // Reads go in turn, so this is the first: none came while posting saw the lock.
      #expect(try await Self.nextCopy(on: viewer) == .clipboard(text))
      #expect(hands.looks.withLock { $0 } == 1)
    }
  }

  @Test("a let go posting saw the screen locked under sends nothing copied, though it unlocked before the read")
  func letGoUnderLock() async throws {
    let hands = FakeHands()
    try await Self.session(.mac, hands: hands) { viewer, _ in
      try await Self.hold(viewer, hands)
      Self.copy(.text(try #require(ClipboardText("made as the screen locked"))), on: hands)
      hands.lockState.withLock { $0 = (locked: true, locks: 1) }
      hands.afterPost.withLock { $0 = { hands.lockState.withLock { $0 = (locked: false, locks: 1) } } }
      try await viewer.input.send(.letGo(LetGo()))
      #expect(try await Self.answer(on: viewer) == .nothingCopied(NothingCopied(heard: 1)))
      #expect(hands.looks.withLock { $0 } == 0)
    }
  }

  @Test("a let go sends nothing copied once posting saw the screen lock after it, though the gate heard of no lock")
  func lockAfterLetGo() async throws {
    let hands = FakeHands()
    try await Self.session(.mac, hands: hands) { viewer, _ in
      try await Self.hold(viewer, hands)
      Self.copy(.text(try #require(ClipboardText("made before the lock"))), on: hands)
      hands.afterPost.withLock { $0 = { hands.lockState.withLock { $0 = (locked: true, locks: 1) } } }
      try await viewer.input.send(.letGo(LetGo()))
      #expect(try await Self.answer(on: viewer) == .nothingCopied(NothingCopied(heard: 1)))
      #expect(hands.looks.withLock { $0 } == 0)
    }
  }

  @Test("files the screen locks on as they are read here, or looked through, go again at a later let go")
  func filesStoppedByALock() async throws {
    let hands = FakeHands()
    var source = Self.files.source
    let look = source.look
    source.look = { url in
      hands.lockState.withLock { $0 = (locked: true, locks: 2) }
      return look(url)
    }
    let report = ClipboardCopy.files([URL(filePath: "/d/report.pdf")])
    try await Self.session(.mac, hands: hands, files: source) { viewer, _ in
      try await Self.hold(viewer, hands)
      let locksAsRead: @Sendable () async -> ClipboardCopy? = {
        hands.lockState.withLock { $0 = (locked: true, locks: 1) }
        return report
      }
      hands.reads.withLock { $0 = (count: { 1 }, copied: locksAsRead) }
      try await viewer.input.send(.letGo(LetGo()))
      #expect(try await Self.answer(on: viewer) == .nothingCopied(NothingCopied(heard: 1)))
      #expect(hands.handedBack.all.count == 1)
      hands.lockState.withLock { $0 = (locked: false, locks: 1) }
      hands.reads.withLock { $0 = (count: { 1 }, copied: { report }) }
      try await Self.hold(viewer, hands)
      try await viewer.input.send(.letGo(LetGo()))
      #expect(try await Self.answer(on: viewer) == .nothingCopied(NothingCopied(heard: 2)))
      #expect(hands.handedBack.all.count == 2)
    }
  }

  @Test("what the session before left on the clipboard as it let go never goes to the viewer that took its place")
  func copyBeforeTakingPlace() async throws {
    let hands = FakeHands()
    let (before, skipped) = (Release(), Release())
    hands.skipping.withLock { $0 = { skipped.open() } }
    let after: @Sendable () async -> Void = { await before.wait() }
    try await Self.session(.mac, hands: hands, after: after) { viewer, _ in
      Self.copy(.text(try #require(ClipboardText("pasted by the viewer before"))), on: hands)
      before.open()
      await skipped.wait()
      try await Self.hold(viewer, hands)
      try await viewer.input.send(.letGo(LetGo()))
      #expect(try await Self.answer(on: viewer) == .nothingCopied(NothingCopied(heard: 1)))
    }
  }

  @Test("input posting dropped as the screen was locked never makes an iPhone hold this Mac")
  func lockedInputHoldsNothing() async throws {
    let hands = FakeHands()
    try await Self.session(.iPhone, hands: hands) { viewer, clock in
      hands.lockState.withLock { $0 = (locked: true, locks: 1) }
      try await Self.hold(viewer, hands)
      hands.lockState.withLock { $0 = (locked: false, locks: 1) }
      Self.copy(.text(try #require(ClipboardText("made after the lock"))), on: hands)
      for _ in 0..<3 {
        clock.advance(by: CopyWatch.every)
        await settle()
      }
      #expect(hands.looks.withLock { $0 } == 0)
    }
  }

  @Test("a look at the clipboard still under way as the viewer lets go reads nothing copied after the let go")
  func lookAcrossLetGo() async throws {
    let hands = FakeHands()
    let counted = Mutex(0)
    let release = Release()
    let earlier = try #require(ClipboardText("made before the let go"))
    let later = try #require(ClipboardText("made after the let go"))
    hands.reads.withLock {
      $0 = (
        count: {
          if counted.withLock({ count in
            count += 1
            return count == 2
          }) {
            await release.wait()
          }
          return 1
        },
        copied: { hands.copies.withLock { $0.isEmpty ? nil : $0.removeFirst() } }
      )
    }
    try await Self.session(.iPhone, hands: hands) { viewer, clock in
      try await Self.hold(viewer, hands)
      await Self.look(clock, times: 1)
      clock.advance(by: CopyWatch.every)
      await eventually { counted.withLock { $0 } == 2 }
      // The let go reads what was copied before it, which the viewer hears once that read is over.
      hands.copies.withLock { $0 = [.text(earlier)] }
      try await viewer.input.send(.letGo(LetGo()))
      #expect(try await Self.nextCopy(on: viewer) == .clipboard(earlier))
      hands.copies.withLock { $0 = [.text(later)] }
      release.open()
      // The look under way ends, and the watch waits for the next, the viewer holding the Mac no more.
      await clock.until(asleep: CopyWatch.every)
      #expect(hands.looks.withLock { $0 } == 1)
      #expect(hands.copies.withLock { $0.count } == 1)
      // The next let go reads what was copied after the last, and reads go in turn: the look let go read nothing.
      try await Self.hold(viewer, hands)
      try await viewer.input.send(.letGo(LetGo()))
      #expect(try await Self.nextCopy(on: viewer) == .clipboard(later))
      #expect(hands.looks.withLock { $0 } == 2)
    }
  }

  // The first answer to a let go the viewer hears: what was copied, or that nothing was.
  private static func answer(on viewer: Link) async throws -> ControlMessage {
    while true {
      let message = try await viewer.control.receive()
      switch message {
      case .clipboard, .filesOffered, .nothingCopied:
        return message
      default:
        continue
      }
    }
  }

  // Waits for `wanted` among the notices the viewer hears.
  private static func notice(_ wanted: Notice, on viewer: Link) async throws {
    while true {
      if case .notice(let notice) = try await viewer.control.receive(), notice == wanted {
        return
      }
    }
  }
}
