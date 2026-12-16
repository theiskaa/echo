import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

// A drag carried out of the picture, against the lock as its offer is made.
extension HostSessionInputTests {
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
      wires.press.yield(.down(stops: gate.stops))
      await eventually { hands.dragCounts.withLock { $0 } == 1 }
      hands.drag.withLock { $0 = DragLook.Named(count: 1, files: [URL(filePath: "/d/report.pdf")], promises: 0) }
      wires.press.yield(.draggedOut)
      wires.press.finish()
      try await group.waitForAll()
    }
    #expect(locked.withLock { $0 })
    #expect(try await SessionFixture.firstSaid(on: viewer, from: host) == .notice(.ended))
    close()
  }
}
