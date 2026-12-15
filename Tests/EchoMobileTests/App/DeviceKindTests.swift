import EchoFront
import Testing

@testable import EchoMobile

@MainActor
struct DeviceKindTests {
  @Test("an iPhone heats a step sooner than an iPad")
  func heatsSooner() {
    var phone = HeatSteps(ahead: DeviceKind.iPhone.heatAhead)
    var pad = HeatSteps(ahead: DeviceKind.iPad.heatAhead)
    phone.read(.fair, at: .zero)
    pad.read(.fair, at: .zero)
    #expect(phone.held == .warm)
    #expect(pad.held == .fair)
  }

  @Test("an iPhone's screen sleeps after 3 minutes, and 30 seconds in Low Power Mode")
  func quietTimes() {
    var lowPower = SavingFacts()
    lowPower.lowPowerMode = true
    #expect(SavingRule.saving(SavingFacts(), heat: .cool, quiet: DeviceKind.iPhone.quiet).quietAfter == .seconds(180))
    #expect(SavingRule.saving(lowPower, heat: .cool, quiet: DeviceKind.iPhone.quiet).quietAfter == .seconds(30))
    #expect(DeviceKind.iPhone.quiet.sleepsSoonerInLowPowerMode)
  }

  @Test("an iPad in Low Power Mode keeps a still picture's screen lit 2 minutes, its own Auto-Lock there, not 5")
  func iPadTwoMinutes() {
    var facts = SavingFacts()
    facts.lowPowerMode = true
    let saved = SavingRule.saving(facts, heat: .cool, quiet: DeviceKind.iPad.quiet)
    #expect(saved.cap == .thirty)
    #expect(saved.quietAfter == .seconds(120))
    #expect(SavingRule.saving(SavingFacts(), heat: .cool, quiet: DeviceKind.iPad.quiet).quietAfter == .seconds(300))
    #expect(DeviceKind.iPad.quiet.sleepsSoonerInLowPowerMode)
  }

  @Test("an iPad has a menu bar and an iPhone doesn't")
  func menuBar() {
    #expect(DeviceKind.iPad.menuBar)
    #expect(!DeviceKind.iPhone.menuBar)
  }
}
