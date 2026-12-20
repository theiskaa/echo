import Testing

@testable import EchoMobile

@MainActor
struct BackgroundTimeTests {
  // The system's side under test: whether it gives time, whether that runs out as it is given, what runs out later as
  // the test says, and what was let go, in order.
  @MainActor
  private final class System {
    var gives = true
    var runsOutAtOnce = false
    var ranOut: [Int: @MainActor @Sendable () -> Void] = [:]
    var ended: [Int] = []
    private var given = 100

    var grant: BackgroundTime.Grant {
      BackgroundTime.Grant(
        begin: { [self] _, ranOut in
          guard gives else {
            return nil
          }
          given += 1
          let time = given
          self.ranOut[time] = ranOut
          if runsOutAtOnce {
            ranOut()
          }
          return time
        },
        end: { [self] in ended.append($0) }
      )
    }
  }

  // Who holds the time: how often it was told the time ran out, and the time it asked for again as it did.
  @MainActor
  private final class Holder {
    var told = 0
    var again: Int?
  }

  private let system = System()
  private let holder = Holder()

  @Test("time the system doesn't give is never held, and letting it go asks nothing of the system")
  func notGiven() {
    system.gives = false
    let time = BackgroundTime(grant: system.grant)
    let taken = time.begin(named: "closing") {}
    #expect(!time.isHeld)
    time.end(taken)
    #expect(system.ended.isEmpty)
  }

  @Test("time that runs out as it is given is let go of at once, once, and never held")
  func runsOutAtOnce() {
    system.runsOutAtOnce = true
    let time = BackgroundTime(grant: system.grant)
    let taken = time.begin(named: "closing") { [holder] in holder.told += 1 }
    #expect(holder.told == 1)
    #expect(!time.isHeld)
    #expect(system.ended == [101])
    time.end(taken)
    #expect(system.ended == [101])
  }

  @Test("time that runs out after a second pause began lets go of its own alone, and the second is still held")
  func runsOutAfterAnother() throws {
    let time = BackgroundTime(grant: system.grant)
    _ = time.begin(named: "closing") {}
    let second = time.begin(named: "closing") {}
    let ranOut = try #require(system.ranOut[101])
    ranOut()
    #expect(system.ended == [101])
    #expect(time.isHeld)
    time.end(second)
    #expect(system.ended == [101, 102])
    #expect(!time.isHeld)
  }

  @Test("time asked for again as earlier time runs out at once lets go of the earlier, and holds the later")
  func askedAgainAsItRunsOut() throws {
    system.runsOutAtOnce = true
    let time = BackgroundTime(grant: system.grant)
    _ = time.begin(named: "closing") { [holder, system] in
      system.runsOutAtOnce = false
      holder.again = time.begin(named: "closing") {}
    }
    #expect(system.ended == [101])
    #expect(time.isHeld)
    time.end(try #require(holder.again))
    #expect(system.ended == [101, 102])
    #expect(!time.isHeld)
  }

  @Test("time let go of that the system says ran out tells its holder nothing")
  func ranOutAfterLetGo() throws {
    let time = BackgroundTime(grant: system.grant)
    let taken = time.begin(named: "closing") { [holder] in holder.told += 1 }
    time.end(taken)
    let ranOut = try #require(system.ranOut[101])
    ranOut()
    #expect(holder.told == 0)
    #expect(system.ended == [101])
  }

  @Test("time let go of is let go of once, however often its holder lets go")
  func endedOnce() {
    let time = BackgroundTime(grant: system.grant)
    let taken = time.begin(named: "closing") {}
    time.end(taken)
    time.end(taken)
    #expect(system.ended == [101])
    #expect(!time.isHeld)
  }
}
