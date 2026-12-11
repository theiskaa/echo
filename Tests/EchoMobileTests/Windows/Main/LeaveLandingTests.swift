import Testing

@testable import EchoMobile

struct LeaveLandingTests {
  @Test(
    "Disconnect of a visit the Mac let in lands on the home, wherever it was opened",
    arguments: [LeaveLanding.home, .add, .page]
  )
  func letInLandsHome(began: LeaveLanding) {
    #expect(LeaveLanding.of(letIn: true, began: began, anyPaired: true) == .home)
  }

  @Test("Cancel on a visit opened from a row lands on the home")
  func cancelFromRow() {
    #expect(LeaveLanding.of(letIn: false, began: .home, anyPaired: true) == .home)
  }

  @Test("Cancel on a pairing begun in Add a Mac lands on Add a Mac")
  func cancelFromAdd() {
    #expect(LeaveLanding.of(letIn: false, began: .add, anyPaired: true) == .add)
  }

  @Test("Cancel on a visit opened from a Mac's page lands on that page")
  func cancelFromPage() {
    #expect(LeaveLanding.of(letIn: false, began: .page, anyPaired: true) == .page)
    #expect(LeaveLanding.of(letIn: false, began: .page, anyPaired: false) == .page)
  }

  @Test("with nothing paired it lands on Add a Mac, never on No Macs yet")
  func nothingPaired() {
    #expect(LeaveLanding.of(letIn: false, began: .home, anyPaired: false) == .add)
    #expect(LeaveLanding.of(letIn: true, began: .page, anyPaired: false) == .add)
  }
}
