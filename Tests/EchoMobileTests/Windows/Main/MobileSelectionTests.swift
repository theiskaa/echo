import Testing

@testable import EchoMobile

struct MobileSelectionTests {
  @Test("choosing another Mac while a visit shows switches to it")
  func switches() {
    #expect(MobileSelection.of("studio", visiting: "isswork") == .open)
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
