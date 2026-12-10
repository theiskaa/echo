import Testing

@testable import EchoMobile

struct SignalReadingsTests {
  @Test("the first reading waits for the network's first path, and says what that path and the device say by then")
  func firstReading() {
    var readings = SignalReadings()
    readings.facts.lowPowerMode = true
    #expect(readings.next() == nil)
    readings.facts.heat = .warm
    #expect(readings.next() == nil)
    readings.path(satisfied: true, metered: false, lowDataMode: true)
    var expected = SavingFacts()
    expected.lowPowerMode = true
    expected.heat = .warm
    expected.lowDataMode = true
    #expect(readings.next() == expected)
  }

  @Test("after the first, a reading is told only when it differs from the last one told")
  func changes() {
    var readings = SignalReadings()
    readings.path(satisfied: true, metered: false, lowDataMode: false)
    #expect(readings.next() == SavingFacts())
    #expect(readings.next() == nil)
    readings.path(satisfied: false, metered: true, lowDataMode: true)
    #expect(readings.next() == nil)
    readings.facts.onPower = true
    #expect(readings.next()?.onPower == true)
    #expect(readings.next() == nil)
  }
}
