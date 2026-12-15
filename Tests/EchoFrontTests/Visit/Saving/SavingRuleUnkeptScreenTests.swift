import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

struct SavingRuleUnkeptScreenTests {
  @Test("a device whose screen Echo doesn't keep lit caps as any does, and its screen never sleeps sooner")
  func capsAlone() {
    for heat in [Heat.cool, .fair, .warm, .hot] {
      for lowPower in [false, true] {
        var facts = SavingFacts()
        facts.heat = heat
        facts.lowPowerMode = lowPower
        let kept = ScreenQuiet(usual: .seconds(300), lowPower: .seconds(30))
        let saved = SavingRule.saving(facts, heat: heat, quiet: nil)
        let lit = SavingRule.saving(facts, heat: heat, quiet: kept)
        #expect(saved.cap == lit.cap)
        #expect(saved.reason == lit.reason)
        #expect(saved.note == lit.note)
        #expect(saved.quietAfter == nil)
        #expect(!saved.shown(saveEnergy: true, usualQuiet: nil).sleepsSooner)
      }
    }
  }

  @Test("its log line says the system keeps its screen, and nothing of power where the device doesn't say")
  func logLine() {
    var facts = SavingFacts()
    facts.heat = .hot
    facts.onPower = nil
    #expect(
      SavingRule.saving(facts, heat: .hot, quiet: nil).logLine
        == "at most 15 pictures a second, the screen as the system keeps it, for hot; heat hot held at hot, "
        + "Low Power Mode off, unmetered, Low Data Mode off, Save Energy on"
    )
  }
}
