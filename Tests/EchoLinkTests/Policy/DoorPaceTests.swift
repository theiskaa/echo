import Testing

@testable import EchoLink

struct DoorPaceTests {
  @Test("a connection that leaves without being let in takes a place of its address, and they come back one at a time")
  func left() {
    var pace = DoorPace<String>(room: 3, every: .seconds(1))
    #expect(pace.free(for: "a", at: .seconds(10)) == 3)
    pace.left("a", at: .seconds(10))
    pace.left("a", at: .seconds(10))
    #expect(pace.free(for: "a", at: .seconds(10)) == 1)
    #expect(pace.free(for: "a", at: .milliseconds(10_999)) == 1)
    #expect(pace.free(for: "a", at: .seconds(11)) == 2)
    #expect(pace.free(for: "a", at: .seconds(12)) == 3)
    #expect(pace.free(for: "a", at: .seconds(60)) == 3)
  }

  @Test("a place that began to come back isn't set back by a connection that leaves after it")
  func leavesLater() {
    var pace = DoorPace<String>(room: 2, every: .seconds(1))
    pace.left("a", at: .zero)
    pace.left("a", at: .milliseconds(900))
    #expect(pace.free(for: "a", at: .seconds(1)) == 1)
    #expect(pace.free(for: "a", at: .seconds(2)) == 2)
  }

  @Test("an address with no place left takes none of another's, so a crowd never slows a Mac somewhere else")
  func ownPlaces() {
    var pace = DoorPace<String>(room: 2, every: .seconds(1))
    for _ in 0..<100 {
      pace.left("crowd", at: .zero)
    }
    #expect(pace.free(for: "crowd", at: .zero) == 0)
    #expect(pace.free(for: "paired", at: .zero) == 2)
  }

  @Test("a crowd from one address that is never let in is taken no faster than a place comes back, once they are gone")
  func crowd() {
    var pace = DoorPace<String>(room: 4, every: .seconds(1))
    var taken = 0
    // A crowd that fills every free place every 10 ms for a minute, each connection leaving at once.
    for tick in 0...6000 {
      let now = Duration.milliseconds(tick * 10)
      for _ in 0..<pace.free(for: "crowd", at: now) {
        pace.left("crowd", at: now)
        taken += 1
      }
    }
    #expect(taken == 4 + 60)
  }

  @Test("four doors' worth of one viewer's probes at once, then a standby each second for an hour, all find a place")
  func oneViewer() {
    var pace = DoorPace<String>()
    var turnedAway = 0
    let probes = Array(repeating: Duration.zero, count: Doorway.room * 4)
    let hour = 1...3600
    let standbys: [Duration] = hour.map { .seconds($0) }
    for now in probes + standbys {
      if pace.free(for: "viewer", at: now) == 0 {
        turnedAway += 1
      }
      pace.left("viewer", at: now)
    }
    #expect(turnedAway == 0)
  }

  @Test("the door remembers 64 addresses, and past them forgets only the one whose places come back soonest")
  func remembered() {
    var pace = DoorPace<Int>()
    for address in 0..<64 {
      pace.left(address, at: .milliseconds(address))
    }
    pace.left(64, at: .milliseconds(500))
    #expect(pace.free(for: 0, at: .milliseconds(500)) == DoorPace<Int>.room)
    for address in 1...64 {
      #expect(pace.free(for: address, at: .milliseconds(500)) == DoorPace<Int>.room - 1)
    }
  }
}
