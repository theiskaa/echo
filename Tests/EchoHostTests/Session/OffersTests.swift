import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

// Files and pictures copied on the shared Mac, offered as the viewer lets go and fetched by it, against a session.
@Suite(.timeLimit(.minutes(1)))
struct OffersTests {
  // How a fetch was answered: refused, or offered and received whole into the viewer's tree, by the names at its top.
  enum Fetched: Equatable {
    case refused(FileRefusal)
    case received(FileOffer, [String])
    case ended
  }

  let keys = (
    viewer: KeyHash.sample("viewer"),
    host: KeyHash.sample("host")
  )
  static let files = FileTree([
    "/d": .folder, "/d/report.pdf": .file(Data("%PDF".utf8), runs: false), "/d/notes": .folder,
    "/d/notes/a.txt": .file(Data("hello".utf8), runs: false),
  ])
  static let report = ClipboardCopy.files([URL(filePath: "/d/report.pdf")])

  /// More than the credit window, copied on the shared Mac as /d/big.
  static var big: FileTree {
    FileTree(["/d": .folder, "/d/big": .file(.noise(4 * FileCredit.window), runs: false)])
  }

  // A session on the shared Mac whose clipboard finds these copies in turn, run while `body` plays the viewer.
  func session<Value>(
    copies: [ClipboardCopy?],
    hands: FakeHands = FakeHands(),
    screen: FakeScreen = FakeScreen(),
    pause: @escaping @Sendable (Duration) async throws -> Void = ManualClock.never,
    landing: Landing = .refusing,
    sent: @escaping @Sendable (String, Int) async -> Void = { _, _ in },
    files: FileSource = Self.files.source,
    _ body: (Link) async throws -> Value
  ) async throws -> Value {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    hands.copies.withLock { $0 = copies }
    async let session: Void = Self.serve(
      host,
      hands: hands,
      screen: screen,
      pause: pause,
      landing: landing,
      sent: sent,
      files: files
    )
    // Answered once the session runs, so what the viewer opens comes to the session, not before it.
    _ = try await Self.answered(on: viewer)
    let value = try await body(viewer)
    close()
    _ = await session
    return value
  }

  // A session that may control, on `host`, offering what `hands` copied, read from `files`, and holding the fetches the
  // link cuts in `fetches`; it ends as the link does or as `ended` says, posts only once `after` returns, its sends are
  // paced by `paceWait` and the viewer is too quiet as `quietWait` says.
  static func serve(
    _ host: Link,
    hands: FakeHands,
    screen: FakeScreen = FakeScreen(),
    pause: @escaping @Sendable (Duration) async throws -> Void = ManualClock.never,
    landing: Landing = .refusing,
    sent: @escaping @Sendable (String, Int) async -> Void = { _, _ in },
    fetches: HeldTransfers<Offered>? = nil,
    files: FileSource,
    ended: AsyncStream<Closing> = AsyncStream { _ in },
    after: (@Sendable () async -> Void)? = nil,
    paceWait: @escaping @Sendable (Duration) async throws -> Void = { _ in },
    quietWait: @escaping @Sendable (Duration) async throws -> Void = ManualClock.never
  ) async {
    _ = try? await HostSession.run(
      host,
      capturing: screen.capturing,
      posting: hands.posting,
      pause: pause,
      ended: ended,
      landing: landing,
      sent: sent,
      fetches: fetches,
      files: files,
      paceWait: paceWait,
      quietWait: quietWait,
      dragWait: { _ in },
      after: after
    )
  }

  // Hands whose clipboard holds /d/big.
  static func copyingBig() -> FakeHands {
    let hands = FakeHands()
    hands.copies.withLock { $0 = [.files([URL(filePath: "/d/big")])] }
    return hands
  }

  // Asks for what the viewer was offered at its let go on a stream of its own, and accepts the offer it is answered
  // with: the stream and the offer. One answered otherwise fails the test.
  static func fetchAccepted(on viewer: Link) async throws -> (stream: SideStream<FileMessage>, offer: FileOffer) {
    let offered = try await offered(viewer)
    let stream = try await viewer.openFileStream()
    try await stream.send(.fetch(try #require(FileFetch(id: offered.id))))
    guard case .offer(let offer) = try await stream.next() else {
      Issue.record("no offer came")
      throw CancellationError()
    }
    try await stream.send(.accept)
    return (stream, offer)
  }

  // Whether a clock probe sent now is answered; the control lane is read in order, so what came before it was read.
  @discardableResult
  static func answered(on viewer: Link) async throws -> Bool {
    let id = UInt32.random(in: 1...UInt32.max)
    try await viewer.control.send(.clockProbe(ClockProbe(id: id, sent: 42)))
    while true {
      if case .clockReply(let reply) = try await viewer.control.receive(), reply.id == id {
        return true
      }
    }
  }

  // Lets go, and reads the control lane until the shared Mac says something of what was copied.
  static func letGo(_ viewer: Link) async throws -> ControlMessage {
    try await viewer.input.send(.letGo(LetGo()))
    while true {
      let message = try await viewer.control.receive()
      switch message {
      case .filesOffered, .notice(.filesUnreadable):
        return message
      default:
        continue
      }
    }
  }

  // Lets go, expecting an offer.
  static func offered(_ viewer: Link) async throws -> FilesOffered {
    guard case .filesOffered(let offered) = try await letGo(viewer) else {
      Issue.record("nothing was offered")
      throw CancellationError()
    }
    return offered
  }

  // Fetches an offer on a new stream, taking what comes into `target`, as a viewer does.
  static func fetch(_ id: UInt32, on viewer: Link, into target: FileTree = FileTree()) async throws -> Fetched {
    let stream = try await viewer.openFileStream()
    try await stream.send(.fetch(try #require(FileFetch(id: id))))
    let fetched: Fetched
    switch try await stream.next() {
    case .offer(let offer):
      try await stream.send(.accept)
      let arrival = await FileReceiving.receive(offer, on: stream, into: target.store(at: "/in"))
      if case .arrived(let roots) = arrival {
        try await stream.send(.landed(FileLanding(outcome: .onClipboard, name: roots.first ?? "")))
        fetched = .received(offer, roots)
      } else {
        fetched = .ended
      }
    case .refuse(let refusal):
      fetched = .refused(refusal)
    default:
      fetched = .ended
    }
    try? await stream.finish()
    await stream.end()
    return fetched
  }

  // Whether nothing more comes on a stream: it ended, or was cut, as a read cut short cuts it.
  static func ended(_ stream: SideStream<FileMessage>) async -> Bool {
    let next = try? await stream.next()
    return next == nil
  }

  @Test("files copied here are offered on a let go and fetched whole, told to the picture, and a picture as one item")
  func offeredAndFetched() async throws {
    let png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2])
    let copies = [ClipboardCopy.files([URL(filePath: "/d/report.pdf"), URL(filePath: "/d/notes")]), .picture(png)]
    let target = FileTree()
    let screen = FakeScreen()
    try await session(copies: copies, screen: screen) { viewer in
      let files = try await Self.offered(viewer)
      #expect(files.purpose == .pastedFiles)
      #expect(files.items == 3)
      #expect(files.bytes == 9)
      #expect(files.name == "report.pdf")
      let fetched = try await Self.fetch(files.id, on: viewer, into: target)
      let offer = try #require(FileOffer(purpose: .pastedFiles, items: 3, bytes: 9, name: "report.pdf"))
      #expect(fetched == .received(offer, ["report.pdf", "notes"]))
      #expect(target.node("/in/notes/a.txt") == .file(Data("hello".utf8), runs: false))
      #expect(screen.sideSent.withLock { $0 } > Int(files.bytes))
      let picture = try await Self.offered(viewer)
      #expect(picture.purpose == .pastedPicture)
      #expect(picture.items == 1)
      #expect(picture.bytes == UInt64(png.count))
      #expect(picture.id > files.id)
    }
  }

  @Test("files whose walk outlasts control here are never offered, so nothing of their names leaves")
  func controlEndsDuringTheWalk() async throws {
    let hands = FakeHands()
    let text = try #require(ClipboardText("after"))
    var walking = Self.files.source
    let look = walking.look
    walking.look = { url in
      // Control goes as the walk reads the copy: the next ask of Accessibility says so.
      hands.answers.withLock { $0 = [false] }
      return look(url)
    }
    try await session(copies: [Self.report, .text(text)], hands: hands, files: walking) { viewer in
      try await viewer.input.send(.letGo(LetGo()))
      await eventually { hands.copies.withLock { $0.count } == 1 }
      try await viewer.input.send(.letGo(LetGo()))
      // Copies are taken one at a time, so the text comes only once the files were dealt with.
      while true {
        let message = try await viewer.control.receive()
        if case .filesOffered = message {
          Issue.record("files were offered after control ended")
        }
        if message == .clipboard(text) {
          break
        }
      }
    }
  }

  @Test("a newer copy whose walk outlasts control here leaves the files offered before it standing, fetched")
  func newerCopyWalkOutlastsControl() async throws {
    let hands = FakeHands()
    let looks = Mutex(0)
    var walking = Self.files.source
    let look = walking.look
    walking.look = { url in
      // Control goes as the second copy is walked: the next ask of Accessibility says so.
      if looks.withLock({ looks in
        looks += 1
        return looks
      }) > 1 {
        hands.answers.withLock { $0 = [false] }
      }
      return look(url)
    }
    try await session(copies: [Self.report, Self.report], hands: hands, files: walking) { viewer in
      let offered = try await Self.offered(viewer)
      try await viewer.input.send(.letGo(LetGo()))
      await eventually { hands.copies.withLock { $0.isEmpty } && hands.answers.withLock { $0.isEmpty } }
      guard case .received = try await Self.fetch(offered.id, on: viewer) else {
        Issue.record("the files offered weren't sent")
        return
      }
    }
  }

  @Test("text copied once control here ended never goes, and leaves the files offered before it standing, fetched")
  func textThatCantGoLeavesTheOffer() async throws {
    let hands = FakeHands()
    let text = try #require(ClipboardText("after"))
    try await session(copies: [Self.report, .text(text)], hands: hands) { viewer in
      let offered = try await Self.offered(viewer)
      // Control goes before the text is read: the next ask of Accessibility says so.
      hands.answers.withLock { $0 = [false] }
      try await viewer.input.send(.letGo(LetGo()))
      await eventually { hands.answers.withLock { $0.isEmpty } }
      guard case .received = try await Self.fetch(offered.id, on: viewer) else {
        Issue.record("the files offered weren't sent")
        return
      }
    }
  }

  @Test("a copy that can't be read isn't offered, and the viewer is told once a session")
  func unreadable() async throws {
    let missing = ClipboardCopy.files([URL(filePath: "/d/gone")])
    let hands = FakeHands()
    try await session(copies: [missing, missing, Self.report], hands: hands) { viewer in
      #expect(try await Self.letGo(viewer) == .notice(.filesUnreadable))
      try await viewer.input.send(.letGo(LetGo()))
      await eventually { hands.copies.withLock { $0.count } == 1 }
      // The second said nothing, so the next thing said is the offer of the third.
      guard case .filesOffered = try await Self.letGo(viewer) else {
        Issue.record("the viewer was told again")
        return
      }
    }
  }

  @Test("a newer copy takes the offer's place, and an old number, or one already fetched, is refused as gone")
  func replacedAndOnce() async throws {
    try await session(copies: [Self.report, Self.report]) { viewer in
      let first = try await Self.offered(viewer)
      let second = try await Self.offered(viewer)
      #expect(try await Self.fetch(first.id, on: viewer) == .refused(.gone))
      #expect(try await Self.fetch(UInt32.max, on: viewer) == .refused(.gone))
      guard case .received = try await Self.fetch(second.id, on: viewer) else {
        Issue.record("the standing offer wasn't sent")
        return
      }
      #expect(try await Self.fetch(second.id, on: viewer) == .refused(.gone))
    }
  }

  @Test("a fetch is judged again as it comes: one while the screen is locked is refused so")
  func lockedAtFetch() async throws {
    let hands = FakeHands()
    try await session(copies: [Self.report], hands: hands) { viewer in
      let offered = try await Self.offered(viewer)
      hands.lock(true)
      // The lock reaches the session before the fetch: the viewer is told of it first.
      while try await viewer.control.receive() != .notice(.locked) {}
      #expect(try await Self.fetch(offered.id, on: viewer) == .refused(.locked))
      // Handed back to the clipboard, to be offered again once the screen is unlocked.
      await hands.handedBack.until { !hands.handedBack.all.isEmpty }
      #expect(hands.handedBack.all.count == 1)
    }
  }

  @Test("a copy made while the screen is locked isn't read, waits on the clipboard, and is offered once it is unlocked")
  func waitsForUnlock() async throws {
    let hands = FakeHands()
    try await session(copies: [Self.report], hands: hands) { viewer in
      hands.lock(true)
      while try await viewer.control.receive() != .notice(.locked) {}
      try await viewer.input.send(.letGo(LetGo()))
      await settle()
      #expect(hands.looks.withLock { $0 } == 0)
      #expect(hands.copies.withLock { $0.count } == 1)
      hands.lock(false)
      while try await viewer.control.receive() != .notice(.unlocked) {}
      _ = try await Self.offered(viewer)
    }
  }

  @Test("a fetch under way stops once the screen locks, the viewer told it was cancelled, and the copy goes again")
  func lockedDuringFetch() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = Self.copyingBig()
    async let session: Void = Self.serve(host, hands: hands, files: Self.big.source)
    try await Self.answered(on: viewer)
    let (stream, offer) = try await Self.fetchAccepted(on: viewer)
    // Held at the credit window while nothing is read; locked meanwhile.
    hands.lock(true)
    while try await viewer.control.receive() != .notice(.locked) {}
    let target = FileTree()
    let arrival = await FileReceiving.receive(offer, on: stream, into: target.store(at: "/in"))
    #expect(arrival == .failed(.cancelled))
    // Ending this side lets the sender's transfer end.
    await stream.end()
    await hands.handedBack.until { !hands.handedBack.all.isEmpty }
    close()
    _ = await session
  }

  @Test("a fetch held at the credit window stops when the screen locks and unlocks again before any credit comes")
  func lockedAndUnlockedDuringFetch() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = Self.copyingBig()
    async let session: Void = Self.serve(host, hands: hands, files: Self.big.source)
    try await Self.answered(on: viewer)
    let (stream, _) = try await Self.fetchAccepted(on: viewer)
    // Never given credit back, so the sender comes to wait for it; locked and unlocked meanwhile, so no piece after it
    // would see a lock.
    hands.lock(true)
    while try await viewer.control.receive() != .notice(.locked) {}
    hands.lock(false)
    while try await viewer.control.receive() != .notice(.unlocked) {}
    var last: FileMessage?
    while let message = try await stream.next() {
      last = message
      if message == .failed(.cancelled) {
        break
      }
    }
    #expect(last == .failed(.cancelled))
    await stream.end()
    await hands.handedBack.until { !hands.handedBack.all.isEmpty }
    close()
    _ = await session
  }

  @Test(
    "a fetch held at the credit window is cut once the viewer says nothing for the quiet limit on the session's clock"
  )
  func quietOnTheSessionsClock() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = Self.copyingBig()
    let fetches = HeldTransfers<Offered>(pause: ManualClock.never)
    let quiet = ManualClock()
    async let session: Void = Self.serve(
      host,
      hands: hands,
      // Only the wait for the viewer to end its side once a fetch is over returns: at once.
      pause: { duration in
        guard duration != FileGrace.lingering else {
          return
        }
        try await ManualClock.never(duration)
      },
      fetches: fetches,
      files: Self.big.source,
      quietWait: { try await quiet.sleep(for: $0) }
    )
    try await Self.answered(on: viewer)
    let (stream, offer) = try await Self.fetchAccepted(on: viewer)
    // Read, but never given credit back, so the sender comes to wait for it: the cost of each message read, and the
    // stream's end.
    let costs = Told<Int>()
    let ends = Told<Bool>()
    async let reading: Void = {
      while let message = try? await stream.next() {
        costs.record(SideCredit.cost(of: message))
      }
      ends.record(true)
    }()
    // Credit runs out once the next piece at the starting pace wouldn't fit in what may sit unread.
    let pace = SidePace()
    let unread = min(pace.unread, FileCredit.window)
    await costs.until { costs.all.reduce(0, +) + Framing.headerSize + pace.piece > unread }
    let held = costs.all.reduce(0, +)
    // The watch looks six times in each quiet limit, and tells a wait quiet once it heard nothing for all six: five
    // looks on, nothing more came and the stream still stands.
    let look = FileSending.quietLimit / 6
    for _ in 0..<5 {
      await quiet.untilSleeping()
      quiet.advance(by: look)
    }
    await settle()
    #expect(ends.all.isEmpty)
    #expect(costs.all.reduce(0, +) == held)
    // Within two looks more, the fetch is cut; if it isn't, the link is, so the read ends either way.
    for _ in 0..<3 where ends.all.isEmpty && !Task.isCancelled {
      await eventually { quiet.sleeping > 0 || !ends.all.isEmpty }
      quiet.advance(by: look)
    }
    await ends.until { !ends.all.isEmpty }
    if ends.all.isEmpty {
      close()
    }
    await reading
    #expect(ends.all == [true])
    await stream.end()
    // Kept to be taken up: a resume of it is answered with where to go on from, not refused.
    let resuming = try await viewer.openFileStream()
    try await resuming.send(.resume(try #require(FileResume(offer: offer))))
    // Nothing of it was held here, so the sender goes on from the start of the first item whatever the digest.
    let nothing = FileDigest(InlineArray(repeating: 0))
    try await resuming.send(.held(FileHeld(item: 0, offset: 0, digest: nothing)))
    #expect(try await resuming.next() == .from(FileFrom(offset: 0)))
    await resuming.end()
    close()
    _ = await session
  }

  @Test("what the viewer fetched is reported for the banner, and a picture isn't")
  func reportedSent() async throws {
    let sent = Recorder<String>()
    let png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
    let report: @Sendable (String, Int) async -> Void = { name, count in sent.record("\(name) \(count)") }
    try await session(copies: [Self.report, .picture(png)], sent: report) { viewer in
      _ = try await Self.fetch(try await Self.offered(viewer).id, on: viewer)
      let picture = try await Self.offered(viewer).id
      _ = try await Self.fetch(picture, on: viewer)
      // Served after the picture's fetch has wholly ended, report and all.
      #expect(try await Self.fetch(picture, on: viewer) == .refused(.gone))
    }
    #expect(sent.all == ["report.pdf 1"])
  }

  @Test("a stream that starts with neither an offer nor a fetch is ended, and one that says nothing holds no other")
  func door() async throws {
    let clock = ManualClock()
    let pause: @Sendable (Duration) async throws -> Void = { try await clock.sleep(for: $0) }
    try await session(copies: [Self.report], pause: pause) { viewer in
      let offered = try await Self.offered(viewer)
      let stray = try await viewer.openFileStream()
      try await stray.send(.accept)
      #expect(await Self.ended(stray))
      await stray.end()
      let silent = try await viewer.openFileStream()
      guard case .received = try await Self.fetch(offered.id, on: viewer) else {
        Issue.record("a silent stream held the fetch after it")
        return
      }
      // The probes, the Accessibility check and the silent stream's first word wait on the clock.
      await eventually { clock.sleeping == 3 }
      clock.advance(by: FileDoor.firstWord)
      #expect(await Self.ended(silent))
      await silent.end()
    }
  }
}
