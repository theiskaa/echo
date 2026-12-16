import Testing

@testable import EchoApp

@MainActor
struct BannerWordsTests {
  @Test("the banner says what this Mac can't give, and since when the Mac connected only watches or sees nothing")
  func cantGive() {
    #expect(BannerWords.needsScreenRecording == "Echo needs Screen Recording to share it.")
    #expect(BannerWords.needsAccessibility == "To let it control this Mac, turn on Accessibility for Echo.")
    #expect(BannerWords.connected(since: "15:39") == "Connected · since 15:39")
    #expect(BannerWords.watchingOnly(since: "15:39") == "Watching only · since 15:39")
  }
}
