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
    { MobileSettingsWords.thisDevice($0) },
    { MobileSettingsWords.repeatFootnote($0) },
    { MobileSettingsWords.hardwareFootnote($0) },
    { MobileSettingsWords.saveEnergyNote(frames: 30, sleepsSooner: true, here: $0) },
    { MobileSettingsWords.saveEnergyNote(frames: 30, sleepsSooner: false, here: $0) },
    { MobileSettingsWords.forgetDetail("Studio", here: $0) },
  ]

  @Test("every sentence that names an iPad has an iPhone's, the same but for the device and its system")
  func iPhoneHasItsOwn() {
    for sentence in sentences {
      let iPad = sentence(.iPad)
        .replacing("iPadOS", with: "iOS")
        .replacing("iPad", with: "iPhone")
      #expect(sentence(.iPhone) == iPad)
    }
  }

  @Test("no sentence an iPhone shows says iPad, iPadOS or this Mac")
  func iPhoneNeverSaysAnother() {
    for sentence in sentences {
      let said = sentence(.iPhone)
      #expect(!said.contains("iPad"))
      #expect(!said.localizedCaseInsensitiveContains("this Mac"))
    }
  }
}
