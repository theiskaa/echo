import Testing

@testable import EchoMobile

@MainActor
struct SavingPinTests {
  @Test("a launch pins a saving step by its name, and nothing for a name that is no step")
  func step() {
    #expect(SavingPin(arguments: ["saving": "cap15"]) == .cap15)
    #expect(SavingPin(arguments: ["saving": "off"]) == .off)
    #expect(SavingPin(arguments: [:]) == nil)
    #expect(SavingPin(arguments: ["saving": "cap20"]) == nil)
  }
}
