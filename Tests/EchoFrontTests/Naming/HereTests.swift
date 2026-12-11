import Testing

@testable import EchoFront

struct HereTests {
  // Every sentence the shared words say differently for the device in hand, as an iPad and an iPhone show them.
  private let sentences: [(Here) -> String] = [
    { ViewerWords.notAllowed("Studio", here: $0) },
    { ViewerWords.lostPairingBody("Studio", "Desk", here: $0) },
    { ViewerWords.newerThereBody("Studio", here: $0) },
    { ViewerWords.olderThereBody("Studio", here: $0) },
    { ViewerWords.cantDecode("Studio", here: $0) },
    { ViewerWords.cantDecodeHelp($0) },
    { ViewerWords.cantDrawTitle($0) },
    { ViewerWords.checkCodeBody("Studio", here: $0) },
    { ViewerWords.thisDeviceShows($0) },
    { ViewerWords.codesDifferBody("Studio", here: $0) },
    { ViewerWords.savingReason(.warm, here: $0) },
    { ViewerWords.savingReason(.hot, here: $0) },
    { ViewerWords.savingScreen("Studio", here: $0) },
    { ViewerWords.savingHeatFootnote($0) },
    { ViewerWords.savingNote(.warm, name: "Studio", here: $0) },
    { ViewerWords.savingNote(.hot, name: "Studio", here: $0) },
    { MacEditorWords.onlyHere($0) },
    { MacWords.asksToAllow("Studio", here: $0) },
    { MacWords.notOpened($0) },
    { ShortcutWords.refused(.systemKeeps, keys: "⌘Tab", here: $0) },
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
