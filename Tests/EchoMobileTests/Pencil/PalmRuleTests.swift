import Testing

@testable import EchoMobile

struct PalmRuleTests {
  @Test("a finger that lands while the Pencil is down is ignored")
  func pencilDown() {
    var palm = PalmRule()
    palm.pencil(down: true)
    #expect(!palm.takesFinger)
  }

  @Test("a finger after the Pencil lifts is taken")
  func pencilLifted() {
    var palm = PalmRule()
    palm.pencil(down: true)
    palm.pencil(down: false)
    #expect(palm.takesFinger)
  }
}
