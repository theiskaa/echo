import Testing

@testable import EchoMobile

@MainActor
struct MobileSettingsWordsTests {
  @Test("Settings names its switches as the Mac's Settings and the saving card do")
  func switchNames() {
    #expect(MobileSettingsWords.saveEnergy == "Save Energy")
    #expect(MobileSettingsWords.zoomToType == "Zoom to Type")
  }
}
