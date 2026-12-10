import Testing

@testable import EchoMobile

struct SavingFactsTests {
  @Test("an unsatisfied path doesn't lift Low Data Mode")
  func unsatisfiedPath() {
    var facts = SavingFacts()
    facts.path(satisfied: true, metered: true, lowDataMode: true)
    #expect(facts.lowDataMode)
    #expect(facts.metered)
    // As Wi-Fi rejoins, the path carries nothing and reads as unmetered, with no Low Data Mode.
    facts.path(satisfied: false, metered: false, lowDataMode: false)
    #expect(facts.lowDataMode)
    #expect(facts.metered)
    facts.path(satisfied: true, metered: false, lowDataMode: false)
    #expect(!facts.lowDataMode)
    #expect(!facts.metered)
  }
}
