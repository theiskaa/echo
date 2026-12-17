import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

// A drag carried out of the picture, against the lock as its offer is made, and offers withdrawn as they went stale.
extension HostSessionInputTests {
  // What a fetch of `id` on `viewer` gets from `offers`, the session's door handing its stream to them; the link is
  // closed after.
  private func fetched(
    _ id: UInt32,
    from offers: Offers,
    _ wires: HostSession.Wires,
    viewer: Link,
    host: Link,
    close: () -> Void
  ) async throws -> OffersTests.Fetched {
    let gate = wires.gate
    let streams = host.fileStreams()
    let door = Task {
      await FileDoor.sort(
        streams,
        pause: ManualClock.never,
        marking: { gate.mark(locks: 0) },
        arriving: wires.arrive,
        leaving: wires.leave
      )
    }
    let served = Task { await offers.serve(wires.leaving, sent: { _, _ in }) }
    let fetched = try await OffersTests.fetch(id, on: viewer)
    door.cancel()
    await door.value
    await served.value
    close()
    return fetched
  }

  // Posts a press dragged a step, a drag of `files` begun under it, and the pointer carried out, as the reader would;
  // the press stays held.
  private static func dragOut(_ files: [URL], on hands: FakeHands) throws {
    let posting = hands.posting
    _ = posting.post(.click(try #require(Click(button: Click.primary, down: true, count: 1, x: 1, y: 1))))
    _ = posting.post(.pointer(try #require(Pointer(x: 2, y: 2, buttons: [.left]))))
    hands.drag.withLock { $0 = DragLook.Named(count: $0.count + 1, files: files, promises: 0) }
    _ = posting.post(.draggedOut(DraggedOut()))
  }

  @Test("a drag whose offer is made across a lock and an unlock is never offered")
  func dragOfferedAcrossALock() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: SessionFixture.keys.viewer, host: SessionFixture.keys.host)
    let hands = FakeHands()
    let gate = InputGate(true)
    let tree = FileTree(["/d": .folder, "/d/report.pdf": .file(Data("%PDF".utf8), runs: false)])
    let locked = Mutex(false)
    var files = tree.source
    // The screen locks and unlocks as the offer looks at what is dragged.
    files.look = { url in
      if !locked.withLock({ $0 }) {
        locked.withLock { $0 = true }
        gate.lock(true)
        gate.lock(false)
      }
      return tree.source.look(url)
    }
    let session = SessionFixture.made(host, hands: hands, files: files)
    let wires = HostSession.Wires(gate: gate)
    let offers = Offers(for: session, wires)
    let dragging = Task { try await session.drags(wires, offers) }
    try Self.dragOut([URL(filePath: "/d/report.pdf")], on: hands)
    // The exits end after this one, so the drag is done with it once it returns.
    await hands.posting.finish()
    try await dragging.value
    #expect(locked.withLock { $0 })
    #expect(try await SessionFixture.firstSaid(on: viewer, from: host) == .notice(.ended))
    close()
  }

  @Test("withdrawing a drag offer that went stale leaves the newer copy standing in its place, which is still fetched")
  func staleDragLeavesNewerOffer() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: SessionFixture.keys.viewer, host: SessionFixture.keys.host)
    let tree = FileTree(["/d": .folder, "/d/report.pdf": .file(Data("%PDF".utf8), runs: false)])
    let session = SessionFixture.made(host, hands: FakeHands(), files: tree.source)
    let wires = HostSession.Wires(gate: InputGate(true))
    let offers = Offers(for: session, wires)
    let report = [URL(filePath: "/d/report.pdf")]
    let drag = try #require(await offers.stand(drag: report, while: { true }))
    guard case .offered(let copied) = Offered.look(at: .files(report), files: tree.source) else {
      Issue.record("the copy wasn't offered")
      return
    }
    let newer = try #require(await offers.stand(copied, since: await offers.issued, while: { true }))
    await offers.undo(drag.id)
    let fetched = try await fetched(newer.id, from: offers, wires, viewer: viewer, host: host, close: close)
    guard case .received = fetched else {
      Issue.record("the newer copy wasn't sent: \(fetched)")
      return
    }
  }

  @Test("a drag withdrawn as it went stale before it was offered leaves the copy it took the place of standing")
  func withdrawnDragLeavesCopy() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: SessionFixture.keys.viewer, host: SessionFixture.keys.host)
    let tree = FileTree(["/d": .folder, "/d/report.pdf": .file(Data("%PDF".utf8), runs: false)])
    let session = SessionFixture.made(host, hands: FakeHands(), files: tree.source)
    let wires = HostSession.Wires(gate: InputGate(true))
    let offers = Offers(for: session, wires)
    let report = [URL(filePath: "/d/report.pdf")]
    guard case .offered(let copied) = Offered.look(at: .files(report), files: tree.source) else {
      Issue.record("the copy wasn't offered")
      return
    }
    let copy = try #require(await offers.stand(copied, since: await offers.issued, while: { true }))
    // It stood as it was made, then its press ended before it was offered.
    let drag = try #require(await offers.stand(drag: report, while: { true }))
    await offers.undo(drag.id)
    let fetched = try await fetched(copy.id, from: offers, wires, viewer: viewer, host: host, close: close)
    guard case .received = fetched else {
      Issue.record("the copy wasn't sent: \(fetched)")
      return
    }
  }

  @Test("a copy offered stays fetchable while a drag that will take its place stands but isn't offered yet")
  func copyFetchedWhileADragStands() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: SessionFixture.keys.viewer, host: SessionFixture.keys.host)
    let tree = FileTree(["/d": .folder, "/d/report.pdf": .file(Data("%PDF".utf8), runs: false)])
    let session = SessionFixture.made(host, hands: FakeHands(), files: tree.source)
    let wires = HostSession.Wires(gate: InputGate(true))
    let offers = Offers(for: session, wires)
    let report = [URL(filePath: "/d/report.pdf")]
    guard case .offered(let copied) = Offered.look(at: .files(report), files: tree.source) else {
      Issue.record("the copy wasn't offered")
      return
    }
    let copy = try #require(await offers.stand(copied, since: await offers.issued, while: { true }))
    await offers.offered(copy.id)
    // The drag stands, its press not yet asked a last time, as the copy's fetch comes.
    _ = try #require(await offers.stand(drag: report, while: { true }))
    let fetched = try await fetched(copy.id, from: offers, wires, viewer: viewer, host: host, close: close)
    guard case .received = fetched else {
      Issue.record("the copy wasn't sent: \(fetched)")
      return
    }
  }

  @Test("offers that went stale one over the other, undone in either order, leave the one offered before them standing")
  func staleOffersLeaveTheOneOffered() async throws {
    let (_, host, close) = Link.memoryPair(viewer: SessionFixture.keys.viewer, host: SessionFixture.keys.host)
    defer { close() }
    let tree = FileTree(["/d": .folder, "/d/report.pdf": .file(Data("%PDF".utf8), runs: false)])
    let session = SessionFixture.made(host, hands: FakeHands(), files: tree.source)
    let offers = Offers(for: session, HostSession.Wires(gate: InputGate(true)))
    let report = [URL(filePath: "/d/report.pdf")]
    guard case .offered(let copied) = Offered.look(at: .files(report), files: tree.source) else {
      Issue.record("the copy wasn't offered")
      return
    }
    let offered = try #require(await offers.stand(copied, since: await offers.issued, while: { true }))
    await offers.offered(offered.id)
    let copy = try #require(await offers.stand(copied, since: await offers.issued, while: { true }))
    let drag = try #require(await offers.stand(drag: report, while: { true }))
    await offers.undo(copy.id)
    await offers.undo(drag.id)
    #expect(await offers.standingID == offered.id)
    #expect(await offers.issued == offered.id)
  }

  @Test("a drag undone as it went stale counts for nothing, so a copy read before it still stands")
  func undoneDragCountsForNothing() async throws {
    let (_, host, close) = Link.memoryPair(viewer: SessionFixture.keys.viewer, host: SessionFixture.keys.host)
    defer { close() }
    let tree = FileTree(["/d": .folder, "/d/report.pdf": .file(Data("%PDF".utf8), runs: false)])
    let session = SessionFixture.made(host, hands: FakeHands(), files: tree.source)
    let offers = Offers(for: session, HostSession.Wires(gate: InputGate(true)))
    let report = [URL(filePath: "/d/report.pdf")]
    guard case .offered(let copied) = Offered.look(at: .files(report), files: tree.source) else {
      Issue.record("the copy wasn't offered")
      return
    }
    let before = await offers.issued
    let drag = try #require(await offers.stand(drag: report, while: { true }))
    await offers.undo(drag.id)
    #expect(await offers.stand(copied, since: before, while: { true }) != nil)
  }
}
