import Testing

@testable import EchoMobile

struct LeaveLandingTests {
  @Test(
    "Disconnect of a visit the Mac let in lands on the home, wherever it was opened",
    arguments: [LeaveLanding.home, .page]
  )
  func letInLandsHome(began: LeaveLanding) {
    #expect(LeaveLanding.of(letIn: true, began: began) == .home)
  }

  @Test("Cancel on a visit opened from a row or added in the sheet lands on the home")
  func cancelFromHome() {
    #expect(LeaveLanding.of(letIn: false, began: .home) == .home)
  }

  @Test("Cancel on a visit opened from a Mac's page lands on that page")
  func cancelFromPage() {
    #expect(LeaveLanding.of(letIn: false, began: .page) == .page)
  }
}
