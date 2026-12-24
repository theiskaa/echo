import Testing

@testable import EchoMac

@MainActor
struct SharingWordsTests {
  @Test("the banner says what this Mac can't give, and with the panel since when the Mac only watches or sees nothing")
  func cantGive() {
    #expect(SharingWords.needsScreenRecording == "Echo needs Screen Recording to share it.")
    #expect(SharingWords.needsAccessibility == "To let it control this Mac, turn on Accessibility for Echo.")
    #expect(SharingWords.connected(since: "15:39") == "Connected · since 15:39")
    #expect(SharingWords.watchingOnly(since: "15:39") == "Watching only · since 15:39")
  }
}
