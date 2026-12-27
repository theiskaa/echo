import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

// Files and pictures copied on the shared Mac, offered as the viewer lets go and fetched by it, against a session.
extension OffersTests {
  // Presses the primary button and, unless `moving` is false, drags it a step, then waits for the last of them to be
  // posted: told by the time it bears, as a drag carried out just before may still be on its way.
  static func press(_ viewer: Link, hands: FakeHands, moving: Bool = true) async throws {
    let click = try #require(Click(button: Click.primary, down: true, count: 1, x: 1, y: 1))
    var last = SessionFixture.fresh(.click(click))
    try await viewer.input.send(last)
    if moving {
      let move = try #require(Pointer(x: 2, y: 2, buttons: [.left]))
      last = SessionFixture.fresh(.pointer(move))
      try await viewer.input.send(last)
    }
    await eventually { hands.posted.withLock { $0.contains(last) } }
  }

  // Whether the shared Mac offered no drag before the next one, of `next`, which it offers: exits are taken in turn,
  // so an offer of anything before would have come first.
  static func offersNothing(_ viewer: Link, hands: FakeHands, next: URL) async throws -> Bool {
    let offered = try await dragged([next], from: viewer, hands: hands)
    return offered.items.map(\.name) == [next.lastPathComponent]
  }

  @Test("a drag begun under the press is offered as it leaves the picture, by the names it goes by, then fetched")
  func draggedOut() async throws {
    let hands = FakeHands()
    let dragged = [URL(filePath: "/d/report.pdf"), URL(filePath: "/d/notes")]
    let target = FileTree()
    try await session(copies: [], hands: hands) { viewer in
      try await Self.press(viewer, hands: hands)
      hands.drag.withLock { $0 = DragLook.Named(count: $0.count + 1, files: dragged, promises: 0) }
      try await viewer.input.send(.draggedOut(DraggedOut()))
      var offered: DragOffered?
      while offered == nil {
        if case .dragOffered(let message) = try await viewer.control.receive() {
          offered = message
        }
      }
      let drag = try #require(offered)
      #expect(drag.items.map(\.name) == ["report.pdf", "notes"])
      #expect(drag.items.map(\.kind) == [.file, .folder])
      let fetched = try await Self.fetch(drag.id, on: viewer, into: target)
      let offer = try #require(FileOffer(purpose: .dragged, items: 3, bytes: 9, name: "report.pdf"))
      #expect(fetched == .received(offer, ["report.pdf", "notes"]))
      #expect(try await Self.fetch(drag.id, on: viewer) == .refused(.gone))
    }
  }

  // Begins a drag of `files` under a press, carries it out, and reads the control lane until it is offered.
  static func dragged(_ files: [URL], from viewer: Link, hands: FakeHands) async throws -> DragOffered {
    try await press(viewer, hands: hands)
    hands.drag.withLock { $0 = DragLook.Named(count: $0.count + 1, files: files, promises: 0) }
    try await viewer.input.send(.draggedOut(DraggedOut()))
    while true {
      if case .dragOffered(let message) = try await viewer.control.receive() {
        return message
      }
    }
  }

  @Test("a drag takes the place of a copy standing, and a drag fetched while the screen is locked is refused so")
  func dragReplacesCopy() async throws {
    let hands = FakeHands()
    try await session(copies: [Self.report], hands: hands) { viewer in
      let copy = try await Self.offered(viewer)
      let drag = try await Self.dragged([URL(filePath: "/d/notes")], from: viewer, hands: hands)
      #expect(drag.id > copy.id)
      #expect(try await Self.fetch(copy.id, on: viewer) == .refused(.gone))
      hands.lock(true)
      while try await viewer.control.receive() != .notice(.locked) {}
      #expect(try await Self.fetch(drag.id, on: viewer) == .refused(.locked))
      // A drag is the person's act under their press, never offered again by itself.
      #expect(hands.handedBack.all.isEmpty)
    }
  }

  @Test("a drag whose walk the screen locks during is refused so, never left to look like a dropped connection")
  func lockedDuringTheDragsWalk() async throws {
    let hands = FakeHands()
    // Once the drag is fetched, its walk is held at its first look until the lock was heard.
    let (looking, look) = AsyncStream<Void>.makeStream()
    let locked = DispatchSemaphore(value: 0)
    let fetched = Mutex(false)
    var walking = Self.files.source
    let looks = walking.look
    walking.look = { url in
      if fetched.withLock({ asked in
        defer { asked = false }
        return asked
      }) {
        look.yield()
        locked.wait()
      }
      return looks(url)
    }
    try await session(copies: [], hands: hands, files: walking) { viewer in
      let drag = try await Self.dragged([URL(filePath: "/d/notes")], from: viewer, hands: hands)
      fetched.withLock { $0 = true }
      async let answer = Self.fetch(drag.id, on: viewer)
      await looking.first { true }
      hands.lock(true)
      while try await viewer.control.receive() != .notice(.locked) {}
      locked.signal()
      #expect(try await answer == .refused(.locked))
    }
  }

  @Test(
    "a dragged item gone by the time it is fetched fails as unreadable, and one of nothing there isn't offered"
  )
  func draggedItemGone() async throws {
    let hands = FakeHands()
    let files = FileTree([
      "/d": .folder, "/d/report.pdf": .file(Data("%PDF".utf8), runs: false), "/d/notes": .folder,
      "/d/notes/a.txt": .file(Data("hello".utf8), runs: false),
    ])
    try await session(copies: [], hands: hands, files: files.source) { viewer in
      let drag = try await Self.dragged([URL(filePath: "/d/report.pdf")], from: viewer, hands: hands)
      #expect(files.move("/d/report.pdf", to: "/d/moved.pdf"))
      let stream = try await viewer.openFileStream()
      try await stream.send(.fetch(try #require(FileFetch(id: drag.id))))
      #expect(try await stream.next() == .failed(.couldntRead))
      await stream.end()
      try await Self.press(viewer, hands: hands)
      hands.drag.withLock { $0 = DragLook.Named(count: $0.count + 1, files: [URL(filePath: "/d/gone")], promises: 0) }
      try await viewer.input.send(.draggedOut(DraggedOut()))
      #expect(try await Self.offersNothing(viewer, hands: hands, next: URL(filePath: "/d/notes")))
    }
  }

  @Test("a drag the viewer carries out with no press, or one begun before the press, is never offered")
  func dragNotUnderThePress() async throws {
    let hands = FakeHands()
    let dragged = [URL(filePath: "/d/report.pdf")]
    try await session(copies: [], hands: hands) { viewer in
      hands.drag.withLock { $0 = DragLook.Named(count: 5, files: dragged, promises: 0) }
      try await viewer.input.send(.draggedOut(DraggedOut()))
      #expect(try await Self.offersNothing(viewer, hands: hands, next: URL(filePath: "/d/notes")))
      // The drag pasteboard still names the drag before this press.
      try await Self.press(viewer, hands: hands)
      try await viewer.input.send(.draggedOut(DraggedOut()))
      #expect(try await Self.offersNothing(viewer, hands: hands, next: URL(filePath: "/d/report.pdf")))
    }
  }

  @Test("a copy still being read as a drag is offered isn't offered after it, so the drag stays to fetch")
  func slowCopyAfterADrag() async throws {
    let hands = FakeHands()
    hands.readsHeld.withLock { $0.on = true }
    try await session(copies: [Self.report, .files([URL(filePath: "/d/notes")])], hands: hands) { viewer in
      try await viewer.input.send(.letGo(LetGo()))
      await eventually { hands.readsHeld.withLock { $0.waiting.count } == 1 }
      _ = try await Self.dragged([URL(filePath: "/d/notes/a.txt")], from: viewer, hands: hands)
      hands.letRead()
      // Copies are read one after another, so an offer of the first would come before the next's.
      #expect(try await Self.offered(viewer).name == "notes")
    }
  }

  @Test("a drag under a press no move of its own dragged is never offered")
  func dragNotMovedUnderThePress() async throws {
    let hands = FakeHands()
    try await session(copies: [], hands: hands) { viewer in
      try await Self.press(viewer, hands: hands, moving: false)
      let dragged = [URL(filePath: "/d/report.pdf")]
      hands.drag.withLock { $0 = DragLook.Named(count: $0.count + 1, files: dragged, promises: 0) }
      try await viewer.input.send(.draggedOut(DraggedOut()))
      #expect(try await Self.offersNothing(viewer, hands: hands, next: URL(filePath: "/d/notes")))
      // Of the two exits, only the next one's is looked at.
      #expect(hands.dragLooks.withLock { $0 } == 1)
    }
  }

  @Test("a drag under a press this Mac never posted, or one Echo let go of itself, is never offered")
  func dragNotUnderAPostedPress() async throws {
    let hands = FakeHands()
    let dragged = [URL(filePath: "/d/report.pdf")]
    try await session(copies: [], hands: hands) { viewer in
      hands.press.withLock { $0.refuses = true }
      try await Self.press(viewer, hands: hands)
      hands.drag.withLock { $0 = DragLook.Named(count: $0.count + 1, files: dragged, promises: 0) }
      try await viewer.input.send(.draggedOut(DraggedOut()))
      hands.press.withLock { $0.refuses = false }
      #expect(try await Self.offersNothing(viewer, hands: hands, next: URL(filePath: "/d/notes")))
      try await Self.press(viewer, hands: hands)
      hands.letGoOfPress()
      hands.drag.withLock { $0 = DragLook.Named(count: $0.count + 1, files: dragged, promises: 0) }
      try await viewer.input.send(.draggedOut(DraggedOut()))
      #expect(try await Self.offersNothing(viewer, hands: hands, next: URL(filePath: "/d/notes")))
    }
  }

  @Test("a press let go of here after it carried the pointer out, while the drag is looked at, offers nothing")
  func pressLetGoWhileLooked() async throws {
    let hands = FakeHands()
    try await session(copies: [], hands: hands) { viewer in
      try await Self.press(viewer, hands: hands)
      let dragged = [URL(filePath: "/d/report.pdf")]
      hands.drag.withLock { $0 = DragLook.Named(count: $0.count + 1, files: dragged, promises: 0) }
      hands.atNextLook.withLock { $0 = { hands.letGoOfPress() } }
      try await viewer.input.send(.draggedOut(DraggedOut()))
      await eventually { hands.dragLooks.withLock { $0 } == 1 }
      #expect(try await Self.offersNothing(viewer, hands: hands, next: URL(filePath: "/d/notes")))
    }
  }

  @Test("an offer of what is dragged out of the picture, sent by the viewer, is a bad entry at the door")
  func draggedFromTheViewer() async throws {
    try await session(copies: []) { viewer in
      let stream = try await viewer.openFileStream()
      try await stream.send(.offer(try #require(FileOffer(purpose: .dragged, items: 1, bytes: 1, name: "a"))))
      #expect(try await stream.next() == .failed(.badEntry))
      await stream.end()
    }
  }
}
