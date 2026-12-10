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
