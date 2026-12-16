import Testing

@testable import EchoApp

@MainActor
struct SettingsWordsTests {
  @Test("Settings names its switches as the other apps' sentences quote them")
  func switchNames() {
    #expect(SettingsWords.saveEnergy == "Save Energy")
    #expect(SettingsWords.zoomToType == "Zoom to Type")
    #expect(SettingsWords.share == "Share this Mac")
  }
}
