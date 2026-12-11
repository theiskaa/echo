import EchoFront
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct SavingRuleTests {
  // A device whose screen stays lit five minutes for a still picture, and thirty seconds in Low Power Mode.
  private let kind = DeviceKind(
    here: .iPad,
    defaultName: "iPad",
    icon: .iPad,
    quietAfter: .seconds(300),
    lowPowerQuietAfter: .seconds(30),
    heatAhead: 0,
    menuBar: true
  )

  private func saving(_ heat: Heat = .cool, _ change: (inout SavingFacts) -> Void = { _ in }) -> Saving {
    var facts = SavingFacts()
    facts.heat = heat
    change(&facts)
    return SavingRule.saving(facts, heat: heat, kind: kind)
  }

  @Test("a cool iPad on battery and its own Wi-Fi saves nothing")
  func nothing() {
    for heat in [Heat.cool, .fair] {
      let saved = saving(heat)
      #expect(saved.cap == .sixty)
      #expect(saved.quietAfter == kind.quietAfter)
      #expect(saved.reason == nil)
      #expect(saved.note == nil)
    }
    // A metered network alone changes nothing a person feels, and neither does being on power.
    let metered = saving {
      $0.metered = true
      $0.onPower = true
    }
    #expect(metered.cap == .sixty)
    #expect(metered.reason == nil)
  }

  @Test("a warm iPad caps the Mac at 30")
  func warm() {
    let saved = saving(.warm)
    #expect(saved.cap == .thirty)
    #expect(saved.quietAfter == kind.quietAfter)
    #expect(saved.reason == .warm)
    #expect(saved.note == nil)
  }

  @Test("a hot iPad caps at 15 and lets the screen sleep a minute after the last change")
  func hot() {
    let saved = saving(.hot)
    #expect(saved.cap == .fifteen)
    #expect(saved.quietAfter == SavingRule.hotQuietAfter)
    #expect(saved.quietAfter == .seconds(60))
    #expect(saved.reason == .hot)
    #expect(saved.note == .hot)
  }

  @Test("Low Power Mode caps at 30 and takes the device's Low Power Mode quiet time")
  func lowPowerMode() {
    let saved = saving { $0.lowPowerMode = true }
    #expect(saved.cap == .thirty)
    #expect(saved.quietAfter == kind.lowPowerQuietAfter)
    #expect(saved.reason == .lowPowerMode)
    #expect(saved.note == nil)
  }

  @Test("an iPad in Low Power Mode keeps a still picture's screen lit 2 minutes, its own Auto-Lock there, not 5")
  func iPadTwoMinutes() {
    var facts = SavingFacts()
    facts.lowPowerMode = true
    let saved = SavingRule.saving(facts, heat: .cool, kind: .iPad)
    #expect(saved.cap == .thirty)
    #expect(saved.quietAfter == .seconds(120))
    #expect(SavingRule.saving(SavingFacts(), heat: .cool, kind: .iPad).quietAfter == .seconds(300))
    #expect(DeviceKind.iPad.sleepsSoonerInLowPowerMode)
  }

  @Test("Low Data Mode caps at 30")
  func lowDataMode() {
    let saved = saving { $0.lowDataMode = true }
    #expect(saved.cap == .thirty)
    #expect(saved.quietAfter == kind.quietAfter)
    #expect(saved.reason == .lowDataMode)
  }

  @Test("two signals together take the stronger step of each")
  func together() {
    // Hot, with both modes on: heat's cap, and the shortest of the quiet times.
    let hot = saving(.hot) {
      $0.lowPowerMode = true
      $0.lowDataMode = true
    }
    #expect(hot.cap == .fifteen)
    #expect(hot.quietAfter == kind.lowPowerQuietAfter)
    let warm = saving(.warm) { $0.lowPowerMode = true }
    #expect(warm.cap == .thirty)
    #expect(warm.quietAfter == kind.lowPowerQuietAfter)
  }

  @Test("the reason shown is the strongest one")
  func strongest() {
    let both: (inout SavingFacts) -> Void = {
      $0.lowPowerMode = true
      $0.lowDataMode = true
    }
    #expect(saving(.hot, both).reason == .hot)
    #expect(saving(.warm, both).reason == .warm)
    #expect(saving(.fair, both).reason == .lowPowerMode)
    #expect(saving { $0.lowDataMode = true }.reason == .lowDataMode)
  }

  @Test("the heat step held decides, not the reading that has yet to bring it down")
  func heldStep() {
    var facts = SavingFacts()
    facts.heat = .cool
    let saved = SavingRule.saving(facts, heat: .warm, kind: kind)
    #expect(saved.cap == .thirty)
    #expect(saved.reason == .warm)
  }

  @Test("with Save Energy off, Low Power Mode and Low Data Mode change nothing")
  func offModes() {
    let saved = saving {
      $0.saveEnergy = false
      $0.lowPowerMode = true
      $0.lowDataMode = true
    }
    #expect(saved.cap == .sixty)
    #expect(saved.reason == nil)
    #expect(saved.note == nil)
  }

  @Test("with Save Energy off, a warm iPad still caps at 30, and its note says why")
  func offWarm() {
    let warm = saving(.warm) { $0.saveEnergy = false }
    #expect(warm.cap == .thirty)
    #expect(warm.reason == .warm)
    #expect(warm.note == .warm)
    let hot = saving(.hot) { $0.saveEnergy = false }
    #expect(hot.cap == .fifteen)
    #expect(hot.note == .hot)
  }

  @Test("with Save Energy off, the screen keeps its five minutes")
  func offScreen() {
    let saved = saving(.hot) {
      $0.saveEnergy = false
      $0.lowPowerMode = true
    }
    #expect(saved.quietAfter == kind.quietAfter)
  }
}
