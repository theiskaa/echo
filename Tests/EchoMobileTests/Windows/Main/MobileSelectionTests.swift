import Testing

@testable import EchoMobile

struct MobileSelectionTests {
  @Test("choosing another Mac while a visit shows shows its page, and the visit goes on")
  func anotherMacShowsItsPage() {
    #expect(MobileSelection.of("studio", visiting: "isswork") == .page)
  }

  @Test("choosing the visited Mac shows its picture again")
  func pictureAgain() {
    #expect(MobileSelection.of("isswork", visiting: "isswork") == .picture)
  }

  @Test("choosing a Mac with no visit shows its page, as before")
  func page() {
    #expect(MobileSelection.of("studio", visiting: nil) == .page)
  }
}
