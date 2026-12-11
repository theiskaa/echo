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
    #expect(SavingRule.saving(SavingFacts(), heat: .cool, kind: .iPhone).quietAfter == .seconds(180))
    #expect(SavingRule.saving(lowPower, heat: .cool, kind: .iPhone).quietAfter == .seconds(30))
    #expect(DeviceKind.iPhone.sleepsSoonerInLowPowerMode)
  }

  @Test("an iPad has a menu bar and an iPhone doesn't")
  func menuBar() {
    #expect(DeviceKind.iPad.menuBar)
    #expect(!DeviceKind.iPhone.menuBar)
  }

  @Test("an iPhone is named, drawn and spoken of as an iPhone")
  func named() {
    #expect(DeviceKind.iPhone.here == .iPhone)
    #expect(DeviceKind.iPhone.defaultName == "iPhone")
    #expect(DeviceKind.iPhone.icon == .iPhone)
  }
}
