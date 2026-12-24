import Testing

@testable import EchoMac

@MainActor
struct LaterTests {
  @Test("what is made later is made the first time it is needed, and kept")
  func madeOnce() {
    var makes = 0
    let later = Later {
      makes += 1
      return makes
    }
    #expect(later.made == nil)
    #expect([later.now, later.now, later.made] == [1, 1, 1])
  }
}
