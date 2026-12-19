import Testing

@testable import EchoHost

struct DropOutcomeTests {
  @Test("a drop whose press was never made posted nothing, and one posted was taken only when its drag ended taken")
  func fromItsPress() {
    #expect(DropOutcome(pressed: false, taken: nil) == .notPosted)
    #expect(DropOutcome(pressed: false, taken: true) == .notPosted)
    #expect(DropOutcome(pressed: true, taken: nil) == .refused)
    #expect(DropOutcome(pressed: true, taken: false) == .refused)
    #expect(DropOutcome(pressed: true, taken: true) == .taken)
  }
}
