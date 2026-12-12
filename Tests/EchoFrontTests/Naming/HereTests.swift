import Testing

@testable import EchoFront

struct HereTests {
  // One sentence as each device says it.
  private struct Said {
    let sentence: (Here) -> String
    let mac: String
    let iPad: String
    let iPhone: String

    // A sentence that names the device: the same but for the device's name, a Mac's own unless only a device in the
    // hand says it, when a Mac is given the iPad's.
    init(_ sentence: @escaping (Here) -> String, _ iPad: String, onMac mac: String? = nil) {
      self.sentence = sentence
      self.mac = mac ?? iPad
      self.iPad = iPad
      self.iPhone = iPad.replacing("iPad", with: "iPhone")
    }
  }

  // Every sentence the shared words say differently for the device the person is at.
  private let visit: [Said] = [
    Said(
      { ViewerWords.notAllowed("Studio", here: $0) },
      "Studio didn't allow this iPad",
      onMac: "Studio didn't allow this Mac"
    ),
    Said(
      { ViewerWords.scannedCantReach("Studio", here: $0) },
      "Make sure this iPad is on Studio's network, or that Tailscale is on here and on Studio."
    ),
    Said(
      { ViewerWords.lostPairingBody("Studio", "Desk", here: $0) },
      "This iPad lost its pairing. On Studio, forget Desk, then try again.",
      onMac: "This Mac lost its pairing. On Studio, forget Desk, then try again."
    ),
    Said(
      { ViewerWords.newerThereBody("Studio", here: $0) },
      "Studio has a newer Echo than this iPad. Update Echo, then try again.",
      onMac: "Studio has a newer Echo than this Mac. Download the update, then try again."
    ),
    Said(
      { ViewerWords.olderThereBody("Studio", here: $0) },
      "Studio has an older Echo than this iPad. Update it there, then try again.",
      onMac: "Studio has an older Echo than this Mac. Update it there, then try again."
    ),
    Said(
      { ViewerWords.cantDecode("Studio", here: $0) },
      "This iPad can't show Studio's picture",
      onMac: "This Mac can't show Studio's picture"
    ),
    Said(
      { ViewerWords.cantDecodeHelp($0) },
      "If it keeps failing, restart this iPad.",
      onMac: "If it keeps failing, restart this Mac."
    ),
    Said(
      { ViewerWords.cantDrawTitle($0) },
      "This iPad can't draw other screens",
      onMac: "This Mac can't draw other screens"
    ),
    Said(
      { ViewerWords.checkCodeBody("Studio", here: $0) },
      "If Studio shows the same code, tap They Match, then click Allow on Studio.",
      onMac: "If Studio shows the same code, click They Match, then Allow on Studio."
    ),
    Said({ ViewerWords.thisDeviceShows($0) }, "This iPad shows", onMac: "This Mac shows"),
    Said(
      { ViewerWords.codesDifferBody("Studio", here: $0) },
      "The codes didn't match, so this iPad didn't connect. If they differ again, the Mac at that address may not be Studio.",
      onMac:
        "The codes didn't match, so this Mac didn't connect. If they differ again, the Mac at that address may not be Studio."
    ),
  ]

  private let saving: [Said] = [
    Said({ ViewerWords.savingReason(.lowPowerMode, here: $0) }, "Low Power Mode is on"),
    Said({ ViewerWords.savingReason(.lowDataMode, here: $0) }, "Low Data Mode is on"),
    Said({ ViewerWords.savingReason(.warm, here: $0) }, "This iPad is warm"),
    Said({ ViewerWords.savingReason(.hot, here: $0) }, "This iPad is hot"),
    Said(
      { ViewerWords.savingScreen("Studio", here: $0) },
      "This iPad's screen may sleep sooner while Studio's screen is still."
    ),
    Said(
      { ViewerWords.savingHeatFootnote($0) },
      "A warm iPad slows the picture even with Save Energy off, to protect it."
    ),
    Said(
      { ViewerWords.savingNote(.warm, name: "Studio", here: $0) },
      "This iPad is warm. Studio's picture is slower until it cools."
    ),
    Said(
      { ViewerWords.savingNote(.hot, name: "Studio", here: $0) },
      "This iPad is hot. Studio's picture is slower until it cools."
    ),
  ]

  private let macsAndSettings: [Said] = [
    Said(
      { MacWords.asksToAllow("Studio", here: $0) },
      "Opening it asks Studio to allow this iPad.",
      onMac: "Opening it asks Studio to allow this Mac."
    ),
    Said({ MacWords.notOpened($0) }, "Not opened from this iPad yet", onMac: "Not opened from this Mac yet"),
    Said({ MacEditorWords.onlyHere($0) }, "Only this iPad uses this name.", onMac: "Only this Mac uses this name."),
    Said(
      { ShortcutWords.refused(.needsModifier, keys: "A", here: $0) },
      "A needs ⌘, ⌃ or ⌥, so every other key still goes to the other Mac."
    ),
    Said({ ShortcutWords.refused(.echoUses, keys: "⌘,", here: $0) }, "Echo's menus use ⌘,."),
  ]

  @Test("every sentence that names the device says each device's own, letter for letter")
  func eachDeviceSaysItsOwn() {
    for said in visit + saving + macsAndSettings {
      #expect(said.sentence(.mac) == said.mac)
      #expect(said.sentence(.iPad) == said.iPad)
      #expect(said.sentence(.iPhone) == said.iPhone)
    }
  }

  @Test("a shortcut the system keeps names each device's own system")
  func systemNamed() {
    let said = [Here.mac, .iPad, .iPhone].map { ShortcutWords.refused(.systemKeeps, keys: "⌘Tab", here: $0) }
    #expect(
      said == ["macOS keeps ⌘Tab for itself.", "iPadOS keeps ⌘Tab for itself.", "iOS keeps ⌘Tab for itself."]
    )
  }
}
