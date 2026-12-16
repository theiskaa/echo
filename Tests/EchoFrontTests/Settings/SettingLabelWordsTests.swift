import Testing

@testable import EchoFront

struct SettingLabelWordsTests {
  @Test("the switches and rows both apps name, and their sentences quote, keep their names")
  func names() {
    #expect(SettingLabelWords.saveEnergy == "Save Energy")
    #expect(SettingLabelWords.zoomToType == "Zoom to Type")
    #expect(SettingLabelWords.shareThisMac == "Share this Mac")
    #expect(SettingLabelWords.pairIPhoneOrIPad == "Pair iPhone or iPad")
  }
}
