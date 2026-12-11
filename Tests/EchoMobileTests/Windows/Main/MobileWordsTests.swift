import EchoFront
import Testing

@testable import EchoMobile

@MainActor
struct MobileWordsTests {
  // Every sentence the window and Settings on iOS say differently for the device in hand.
  private let sentences: [(Here) -> String] = [
    { MobileWords.keyUnreadable($0) },
    { MobileWords.yourMacSees($0) },
    { MobileWords.seesAs("Studio", here: $0) },
    { MobileWords.typedHint($0) },
    { MobileSettingsWords.thisDevice($0) },
    { MobileSettingsWords.repeatFootnote($0) },
    { MobileSettingsWords.hardwareFootnote($0) },
    { MobileSettingsWords.saveEnergyNote(frames: 30, sleepsSooner: true, here: $0) },
    { MobileSettingsWords.saveEnergyNote(frames: 30, sleepsSooner: false, here: $0) },
    { MobileSettingsWords.forgetDetail("Studio", here: $0) },
  ]

  @Test("every sentence that names an iPad has an iPhone's, the same but for the device and its system, never a Mac")
  func iPhoneHasItsOwn() {
    for sentence in sentences {
      let said = sentence(.iPhone)
      let iPad = sentence(.iPad)
        .replacing("iPadOS", with: "iOS")
        .replacing("iPad", with: "iPhone")
      #expect(said == iPad)
      #expect(!said.localizedCaseInsensitiveContains("this Mac"))
    }
  }
}
