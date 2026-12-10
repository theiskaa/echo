import Testing

@testable import EchoMobile

struct HeatStepsTests {
  private let minute = HeatSteps.stepDown

  @Test("a hotter reading takes its step at once")
  func hotter() {
    var steps = HeatSteps(ahead: 0)
    steps.read(.warm, at: .zero)
    #expect(steps.held == .warm)
    steps.read(.hot, at: .seconds(1))
    #expect(steps.held == .hot)
    #expect(steps.nextStepDown == nil)
  }

  @Test("cooling steps down one level a minute after the reading fell, and each further minute from the last step down")
  func cooling() {
    var steps = HeatSteps(ahead: 0)
    steps.read(.hot, at: .zero)
    let fell = Duration.seconds(10)
    steps.read(.cool, at: fell)
    #expect(steps.held == .hot)
    #expect(steps.nextStepDown == fell + minute)
    steps.settle(at: fell + minute - .seconds(1))
    #expect(steps.held == .hot)
    steps.settle(at: fell + minute)
    #expect(steps.held == .warm)
    #expect(steps.nextStepDown == fell + minute * 2)
    // Settled late, the next minute still counts from when the last step was due.
    steps.settle(at: fell + minute * 2 + .seconds(5))
    #expect(steps.held == .fair)
    #expect(steps.nextStepDown == fell + minute * 3)
    steps.settle(at: fell + minute * 3)
    #expect(steps.held == .cool)
    #expect(steps.nextStepDown == nil)
  }

  @Test("a reading that dips and comes back within the minute keeps its step")
  func dips() {
    var steps = HeatSteps(ahead: 0)
    steps.read(.warm, at: .zero)
    steps.read(.fair, at: .seconds(5))
    steps.read(.warm, at: .seconds(50))
    #expect(steps.nextStepDown == nil)
    steps.settle(at: .seconds(500))
    #expect(steps.held == .warm)
    // The minute counts afresh from the next time it falls.
    steps.read(.fair, at: .seconds(600))
    #expect(steps.nextStepDown == .seconds(600) + minute)
  }

  @Test("a step held when nobody watched for an hour is gone at the next cool reading")
  func unwatchedForLong() {
    var steps = HeatSteps(ahead: 0)
    steps.read(.hot, at: .zero)
    steps.unwatched(at: .seconds(10))
    steps.read(.cool, at: .seconds(3_610))
    #expect(steps.held == .cool)
    #expect(steps.nextStepDown == nil)
  }

  @Test("half a minute nobody watched counts toward the minute, which runs out from where it was")
  func unwatchedBriefly() {
    var steps = HeatSteps(ahead: 0)
    steps.read(.hot, at: .zero)
    let stopped = Duration.seconds(10)
    steps.unwatched(at: stopped)
    // Told again as the visit ends after its pause: the first time stands.
    steps.unwatched(at: stopped + .seconds(20))
    steps.read(.cool, at: stopped + .seconds(30))
    #expect(steps.held == .hot)
    #expect(steps.nextStepDown == stopped + minute)
    // A minute that began before the watching stopped runs on through it.
    var cooling = HeatSteps(ahead: 0)
    cooling.read(.hot, at: .zero)
    cooling.read(.cool, at: .seconds(5))
    cooling.unwatched(at: stopped)
    cooling.read(.cool, at: stopped + .seconds(30))
    #expect(cooling.held == .hot)
    #expect(cooling.nextStepDown == .seconds(5) + minute)
  }

  @Test("the first reading after nobody watched takes a hotter step at once, and cools no lower than it reads")
  func unwatchedThenRead() {
    var steps = HeatSteps(ahead: 0)
    steps.read(.warm, at: .zero)
    steps.unwatched(at: .seconds(10))
    steps.read(.hot, at: .seconds(3_610))
    #expect(steps.held == .hot)
    steps.unwatched(at: .seconds(3_620))
    steps.read(.warm, at: .seconds(7_220))
    #expect(steps.held == .warm)
    #expect(steps.nextStepDown == nil)
  }

  @Test("a device that heats a step sooner takes the next step's measures")
  func ahead() {
    var steps = HeatSteps(ahead: 1)
    steps.read(.fair, at: .zero)
    #expect(steps.held == .warm)
    steps.read(.warm, at: .seconds(1))
    #expect(steps.held == .hot)
    steps.read(.hot, at: .seconds(2))
    #expect(steps.held == .hot)
  }
}
