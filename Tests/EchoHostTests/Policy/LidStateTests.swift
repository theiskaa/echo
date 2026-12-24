import Testing

@testable import EchoHost

struct LidStateTests {
  @Test("a closed lid counts unless sleep is off, or both a display and power keep the Mac awake closed")
  func closedUnlessKeptAwake() {
    #expect(!LidState(lidClosed: true, sleepOff: true).closed)
    #expect(!LidState(lidClosed: false).closed)
    #expect(LidState(lidClosed: true).closed)
    #expect(LidState(lidClosed: true, otherDisplay: true).closed)
    #expect(LidState(lidClosed: true, onPower: true).closed)
    #expect(!LidState(lidClosed: true, otherDisplay: true, onPower: true).closed)
  }
}
