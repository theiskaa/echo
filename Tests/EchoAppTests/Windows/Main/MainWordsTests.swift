import Testing

@testable import EchoApp

@MainActor
struct MainWordsTests {
  @Test("the page with no Macs quotes Share this Mac")
  func noMacs() {
    #expect(
      MainWords.noMacsDetail
        == "On your other Mac, open Echo and turn on Share this Mac. It shows up here when both are on Tailscale or the "
        + "same network."
    )
  }
}
