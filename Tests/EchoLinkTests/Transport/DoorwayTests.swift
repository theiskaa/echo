import EchoTestSupport
import Synchronization
import Testing

@testable import EchoLink

struct DoorwayTests {
  @Test("past its room, the oldest waiting from the address with the most waiting is turned away, never one let in")
  func crowdedTurnedAway() {
    let doorway = Doorway(room: 3, now: { .zero })
    let turned = Recorder<String>()
    let letIn = doorway.enter(from: "10.0.0.1") { turned.record("let in") }
    doorway.letIn(letIn)
    _ = doorway.enter(from: "10.0.0.2") { turned.record("other") }
    _ = doorway.enter(from: "10.0.0.1") { turned.record("first") }
    _ = doorway.enter(from: "10.0.0.1") { turned.record("second") }
    #expect(turned.all.isEmpty)
    _ = doorway.enter(from: "10.0.0.1") { turned.record("third") }
    #expect(turned.all == ["first"])
  }

  @Test("connections arriving together never share an address's last place, and one let in gives back the one it took")
  func placeTakenAsItWaits() {
    let doorway = Doorway(room: 8, pace: DoorPace(room: 1, every: .seconds(10)), now: { .zero })
    let turned = Recorder<String>()
    let first = doorway.enter(from: "10.0.0.1") { turned.record("first") }
    _ = doorway.enter(from: "10.0.0.1") { turned.record("second") }
    #expect(turned.all == ["second"])
    doorway.letIn(first)
    _ = doorway.enter(from: "10.0.0.1") { turned.record("third") }
    #expect(turned.all == ["second"])
  }

  @Test("a crowd over several addresses turns its own away while it has more waiting than a lone Mac from elsewhere")
  func severalAddresses() {
    let doorway = Doorway(room: 8, now: { .zero })
    let turned = Recorder<String>()
    _ = doorway.enter(from: "10.0.0.1") { turned.record("new Mac") }
    for host in 0..<100 {
      _ = doorway.enter(from: DoorAddress(stringLiteral: "192.168.1.\(host % 3)")) { turned.record("crowd") }
    }
    #expect(turned.all == Array(repeating: "crowd", count: 93))
  }

  @Test("a crowd of one each from as many addresses as the room holds turns away the oldest waiting first")
  func oneEach() {
    let doorway = Doorway(room: 2, now: { .zero })
    let turned = Recorder<String>()
    _ = doorway.enter(from: "10.0.0.1") { turned.record("oldest") }
    _ = doorway.enter(from: "10.0.0.2") { turned.record("second") }
    _ = doorway.enter(from: "10.0.0.3") { turned.record("third") }
    #expect(turned.all == ["oldest"])
  }

  @Test("one connection is charged once: as it leaves waiting, or as it is turned away, and never again after")
  func chargedOnce() {
    let clock = Mutex(Duration.zero)
    let doorway = Doorway(room: 1, pace: DoorPace(room: 2, every: .seconds(10)), now: { clock.withLock { $0 } })
    let letIn = doorway.enter(from: "10.0.0.1") {}
    doorway.letIn(letIn)
    doorway.leave(letIn)
    let left = doorway.enter(from: "10.0.0.1") {}
    doorway.leave(left)
    doorway.leave(left)
    doorway.letIn(left)
    #expect(!doorway.refuses("10.0.0.1"))
    let turned = doorway.enter(from: "10.0.0.1") {}
    let after = doorway.enter(from: "10.0.0.2") {}
    doorway.leave(turned)
    doorway.letIn(after)
    #expect(doorway.refuses("10.0.0.1"))
    #expect(!doorway.refuses("10.0.0.2"))
    clock.withLock { $0 = .seconds(10) }
    #expect(!doorway.refuses("10.0.0.1"))
  }

  @Test("a connection from an address with no place left is turned away at once and never waits")
  func noPlace() {
    let clock = Mutex(Duration.zero)
    let doorway = Doorway(room: 1, pace: DoorPace(room: 1, every: .seconds(1)), now: { clock.withLock { $0 } })
    let turned = Recorder<Int>()
    doorway.leave(doorway.enter(from: "10.0.0.1") {})
    let waiting = doorway.enter(from: "10.0.0.2") { turned.record(2) }
    clock.withLock { $0 = .milliseconds(500) }
    let refused = doorway.enter(from: "10.0.0.1") { turned.record(1) }
    #expect(turned.all == [1])
    doorway.leave(refused)
    doorway.letIn(waiting)
    #expect(turned.all == [1])
    clock.withLock { $0 = .milliseconds(1_200) }
    #expect(!doorway.refuses("10.0.0.1"))
  }

  @Test("a connection whose handshake proved its address and on which no stream came takes a place; none without one")
  func withoutStream() {
    let doorway = Doorway(pace: DoorPace(room: 1, every: .seconds(1)), now: { .zero })
    doorway.leftWithoutStream(from: nil)
    #expect(!doorway.refuses("10.0.0.1"))
    doorway.leftWithoutStream(from: "10.0.0.1")
    #expect(doorway.refuses("10.0.0.1"))
  }

  @Test("connections whose address can't be read are never paced, and share one address in the room")
  func unknown() {
    let doorway = Doorway(room: 2, pace: DoorPace(room: 1, every: .seconds(1)), now: { .zero })
    let turned = Recorder<String>()
    for _ in 0..<3 {
      doorway.leave(doorway.enter(from: nil) { turned.record("left") })
    }
    #expect(turned.all.isEmpty)
    _ = doorway.enter(from: "10.0.0.1") { turned.record("named") }
    for _ in 0..<3 {
      _ = doorway.enter(from: nil) { turned.record("unnamed") }
    }
    #expect(turned.all == ["unnamed", "unnamed"])
  }

  @Test("the place a connection with no address takes is said once")
  func unnamedOnce() {
    let doorway = Doorway(now: { .zero })
    #expect(doorway.unnamed())
    #expect(!doorway.unnamed())
  }
}
