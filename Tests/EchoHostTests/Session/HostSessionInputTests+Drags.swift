import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

// A drag carried out of the picture, against the lock as its offer is made.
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

  @Test("a drag whose offer is made across a lock and an unlock is withdrawn, never offered")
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
    try await withThrowingTaskGroup(of: Void.self) { group in
      group.addTask { try await session.drags(wires, offers) }
      wires.press.yield(.down(stops: gate.stops, ends: 0))
      await eventually { hands.dragCounts.withLock { $0 } == 1 }
      hands.drag.withLock { $0 = DragLook.Named(count: 1, files: [URL(filePath: "/d/report.pdf")], promises: 0) }
      wires.press.yield(.draggedOut)
      wires.press.finish()
      try await group.waitForAll()
    }
    #expect(locked.withLock { $0 })
    #expect(try await SessionFixture.firstSaid(on: viewer, from: host) == .notice(.ended))
    let stale = try await fetched(1, from: offers, wires, viewer: viewer, host: host, close: close)
    #expect(stale == .refused(.gone))
  }

  @Test("withdrawing a drag offer that went stale leaves the newer copy standing in its place, which is still fetched")
  func staleDragLeavesNewerOffer() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: SessionFixture.keys.viewer, host: SessionFixture.keys.host)
    let tree = FileTree(["/d": .folder, "/d/report.pdf": .file(Data("%PDF".utf8), runs: false)])
    let session = SessionFixture.made(host, hands: FakeHands(), files: tree.source)
    let wires = HostSession.Wires(gate: InputGate(true))
    let offers = Offers(for: session, wires)
    let report = [URL(filePath: "/d/report.pdf")]
    let drag = try #require(await offers.stand(drag: report))
    guard case .offered(let copied) = Offered.look(at: .files(report), files: tree.source) else {
      Issue.record("the copy wasn't offered")
      return
    }
    let newer = try #require(await offers.stand(copied))
    await offers.withdraw(drag.id)
    let fetched = try await fetched(newer.id, from: offers, wires, viewer: viewer, host: host, close: close)
    guard case .received = fetched else {
      Issue.record("the newer copy wasn't sent: \(fetched)")
      return
    }
  }

  @Test("a drag whose press ends while its offer is made leaves the copy offered before it standing, still fetched")
  func endedDragLeavesCopy() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: SessionFixture.keys.viewer, host: SessionFixture.keys.host)
    let hands = FakeHands()
    let gate = InputGate(true)
    let wires = HostSession.Wires(gate: gate)
    let tree = FileTree(["/d": .folder, "/d/report.pdf": .file(Data("%PDF".utf8), runs: false)])
    let report = [URL(filePath: "/d/report.pdf")]
    let ended = Mutex(false)
    var files = tree.source
    // The reader takes the press's up as the offer looks at what is dragged.
    files.look = { url in
      if !ended.withLock({ $0 }) {
        ended.withLock { $0 = true }
        wires.pressEnded()
      }
      return tree.source.look(url)
    }
    let session = SessionFixture.made(host, hands: hands, files: files)
    let offers = Offers(for: session, wires)
    guard case .offered(let copied) = Offered.look(at: .files(report), files: tree.source) else {
      Issue.record("the copy wasn't offered")
      return
    }
    let copy = try #require(await offers.stand(copied))
    try await withThrowingTaskGroup(of: Void.self) { group in
      group.addTask { try await session.drags(wires, offers) }
      wires.press.yield(.down(stops: gate.stops, ends: wires.pressEnds.withLock { $0 }))
      await eventually { hands.dragCounts.withLock { $0 } == 1 }
      hands.drag.withLock { $0 = DragLook.Named(count: 1, files: report, promises: 0) }
      wires.press.yield(.draggedOut)
      wires.press.finish()
      try await group.waitForAll()
    }
    #expect(ended.withLock { $0 })
    let fetched = try await fetched(copy.id, from: offers, wires, viewer: viewer, host: host, close: close)
    guard case .received = fetched else {
      Issue.record("the copy wasn't sent: \(fetched)")
      return
    }
  }

  @Test("a drag withdrawn as it went stale, before it was offered, leaves the copy it took the place of standing, fetched")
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
    let copy = try #require(await offers.stand(copied))
    // It stood as it was made, then its press ended before it was offered.
    let drag = try #require(await offers.stand(drag: report))
    await offers.withdraw(drag.id)
    let fetched = try await fetched(copy.id, from: offers, wires, viewer: viewer, host: host, close: close)
    guard case .received = fetched else {
      Issue.record("the copy wasn't sent: \(fetched)")
      return
    }
  }

  @Test("a copy whose offer may no longer stand as it is made leaves the drag offered before it standing, fetched")
  func staleCopyLeavesDrag() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: SessionFixture.keys.viewer, host: SessionFixture.keys.host)
    let tree = FileTree(["/d": .folder, "/d/report.pdf": .file(Data("%PDF".utf8), runs: false)])
    let session = SessionFixture.made(host, hands: FakeHands(), files: tree.source)
    let wires = HostSession.Wires(gate: InputGate(true))
    let offers = Offers(for: session, wires)
    let report = [URL(filePath: "/d/report.pdf")]
    let drag = try #require(await offers.stand(drag: report))
    guard case .offered(let copied) = Offered.look(at: .files(report), files: tree.source) else {
      Issue.record("the copy wasn't offered")
      return
    }
    #expect(await offers.stand(copied, while: { false }) == nil)
    let fetched = try await fetched(drag.id, from: offers, wires, viewer: viewer, host: host, close: close)
    guard case .received = fetched else {
      Issue.record("the drag wasn't sent: \(fetched)")
      return
    }
  }

  @Test("a drag whose press comes up while it is looked for is never offered, though the up waits behind the look")
  func dragUpWhileLooked() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: SessionFixture.keys.viewer, host: SessionFixture.keys.host)
    let hands = FakeHands()
    let gate = InputGate(true)
    let tree = FileTree(["/d": .folder, "/d/report.pdf": .file(Data("%PDF".utf8), runs: false)])
    let session = SessionFixture.made(host, hands: hands, files: tree.source)
    let wires = HostSession.Wires(gate: gate)
    let offers = Offers(for: session, wires)
    // The reader takes the press's up as the drag pasteboard is read for the drag.
    hands.naming.withLock { $0 = { wires.pressEnded() } }
    try await withThrowingTaskGroup(of: Void.self) { group in
      group.addTask { try await session.drags(wires, offers) }
      wires.press.yield(.down(stops: gate.stops, ends: wires.pressEnds.withLock { $0 }))
      await eventually { hands.dragCounts.withLock { $0 } == 1 }
      hands.drag.withLock { $0 = DragLook.Named(count: 1, files: [URL(filePath: "/d/report.pdf")], promises: 0) }
      wires.press.yield(.draggedOut)
      wires.press.finish()
      try await group.waitForAll()
    }
    #expect(try await SessionFixture.firstSaid(on: viewer, from: host) == .notice(.ended))
    close()
  }
}
