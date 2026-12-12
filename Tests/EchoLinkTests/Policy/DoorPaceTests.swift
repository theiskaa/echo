import Testing

@testable import EchoLink

struct DoorPaceTests {
  @Test("a Mac that leaves without being let in takes a place, and the places come back one at a time")
  func left() {
    var pace = DoorPace(room: 3, every: .seconds(1))
    #expect(pace.free(at: .seconds(10)) == 3)
    pace.left(at: .seconds(10))
    pace.left(at: .seconds(10))
    #expect(pace.free(at: .seconds(10)) == 1)
    #expect(pace.free(at: .milliseconds(10_999)) == 1)
    #expect(pace.free(at: .seconds(11)) == 2)
    #expect(pace.free(at: .seconds(12)) == 3)
    #expect(pace.free(at: .seconds(60)) == 3)
  }

  @Test("a place that began to come back isn't set back by a Mac that leaves after it")
  func leavesLater() {
    var pace = DoorPace(room: 2, every: .seconds(1))
    pace.left(at: .zero)
    pace.left(at: .milliseconds(900))
    #expect(pace.free(at: .seconds(1)) == 1)
    #expect(pace.free(at: .seconds(2)) == 2)
  }

  @Test("a door with no place says how long until it has one, however many left it since, and nothing while it has")
  func wait() {
    var pace = DoorPace(room: 2, every: .seconds(1))
    pace.left(at: .zero)
    #expect(pace.wait(at: .zero) == nil)
    pace.left(at: .zero)
    #expect(pace.wait(at: .milliseconds(250)) == .milliseconds(750))
    // Two that were waiting leave with the door shut: three must come back before a place is free.
    pace.left(at: .milliseconds(250))
    pace.left(at: .milliseconds(250))
    #expect(pace.free(at: .milliseconds(2999)) == 0)
    #expect(pace.wait(at: .milliseconds(250)) == .milliseconds(2750))
    #expect(pace.free(at: .seconds(3)) == 1)
    #expect(pace.wait(at: .seconds(3)) == nil)
  }

  @Test("a crowd that is never let in is taken no faster than a place comes back, once the places are gone")
  func crowd() {
    var pace = DoorPace(room: 4, every: .seconds(1))
    var taken = 0
    // A crowd that fills every free place every 10 ms for a minute, each connection leaving at once.
    for tick in 0...6000 {
      let now = Duration.milliseconds(tick * 10)
      for _ in 0..<pace.free(at: now) {
        pace.left(at: now)
        taken += 1
      }
    }
    #expect(taken == 4 + 60)
  }
}
