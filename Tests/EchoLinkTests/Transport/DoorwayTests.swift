import EchoTestSupport
import Network
import Testing

@testable import EchoLink

struct DoorwayTests {
  @Test("past its room, the connection that has waited longest is turned away, never one already let in")
  func oldestTurnedAway() {
    let doorway = Doorway(room: 2, now: { .zero })
    let turned = Recorder<Int>()
    let first = doorway.enter(from: "10.0.0.1") { turned.record(1) }
    _ = doorway.enter(from: "10.0.0.2") { turned.record(2) }
    doorway.letIn(first)
    _ = doorway.enter(from: "10.0.0.3") { turned.record(3) }
    #expect(turned.all.isEmpty)
    _ = doorway.enter(from: "10.0.0.4") { turned.record(4) }
    #expect(turned.all == [2])
    _ = doorway.enter(from: "10.0.0.5") { turned.record(5) }
    #expect(turned.all == [2, 3])
  }

  @Test("a connection let in costs its address nothing as it leaves; one that leaves or is turned away waiting does")
  func charged() {
    let doorway = Doorway(room: 1, pace: DoorPace(room: 1, every: .seconds(1)), now: { .zero })
    let turned = Recorder<String>()
    let letIn = doorway.enter(from: "10.0.0.1") {}
    doorway.letIn(letIn)
    doorway.leave(letIn)
    let left = doorway.enter(from: "10.0.0.2") {}
    doorway.leave(left)
    // Waiting, turned away for the next, which then leaves after it was let in.
    _ = doorway.enter(from: "10.0.0.3") {}
    let after = doorway.enter(from: "10.0.0.4") {}
    doorway.letIn(after)
    // Each let in as it comes, so none turns another away.
    for address: NWEndpoint.Host in ["10.0.0.1", "10.0.0.2", "10.0.0.3", "10.0.0.4"] {
      doorway.letIn(doorway.enter(from: address) { turned.record("\(address)") })
    }
    #expect(turned.all == ["10.0.0.2", "10.0.0.3"])
  }

  @Test("a connection from an address with no place left is turned away at once and never waits, nor counts")
  func noPlace() {
    let doorway = Doorway(room: 1, pace: DoorPace(room: 1, every: .seconds(1)), now: { .zero })
    let turned = Recorder<Int>()
    doorway.leave(doorway.enter(from: "10.0.0.1") {})
    let waiting = doorway.enter(from: "10.0.0.2") { turned.record(2) }
    let refused = doorway.enter(from: "10.0.0.1") { turned.record(1) }
    #expect(turned.all == [1])
    // Leaving after it was turned away takes no second place, and the one waiting is still in.
    doorway.leave(refused)
    doorway.letIn(waiting)
    #expect(turned.all == [1])
  }

  @Test("a connection whose address can't be read is never paced")
  func unknown() {
    let doorway = Doorway(room: 1, pace: DoorPace(room: 1, every: .seconds(1)), now: { .zero })
    let turned = Recorder<Int>()
    for _ in 0..<3 {
      doorway.leave(doorway.enter(from: nil) { turned.record(1) })
    }
    #expect(turned.all.isEmpty)
  }
}
