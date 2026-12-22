import Testing

@testable import EchoFront

struct HereTests {
  // One sentence as each device says it.
  private struct Said {
    let sentence: (Here) -> String
    let mac: String
    let iPad: String
    let iPhone: String

    // A sentence as the iPad and the iPhone say it, and as a Mac does: its own, or the iPad's where only a device in
    // the hand says it.
    init(_ sentence: @escaping (Here) -> String, _ iPad: String, iPhone: String, onMac mac: String? = nil) {
      self.sentence = sentence
      self.mac = mac ?? iPad
      self.iPad = iPad
      self.iPhone = iPhone
    }
  }

  // Every sentence the shared words say differently for the device the person is at.
  private let visit: [Said] = [
    Said(
      { ViewerWords.waitingState(comparing: true, here: $0) },
      "Check the code",
      iPhone: "Check the code",
      onMac: "Waiting for approval"
    ),
    Said(
      { ViewerWords.waitingState(comparing: false, here: $0) },
      "Waiting",
      iPhone: "Waiting",
      onMac: "Waiting for approval"
    ),
    Said(
      { ViewerWords.waitingState(for: "Studio", here: $0) },
      "Waiting",
      iPhone: "Waiting",
      onMac: "Waiting for Studio"
    ),
    Said(
      { ViewerWords.allowTitle("Studio", here: $0) },
      "Click Allow on Studio",
      iPhone: "Click Allow on Studio",
      onMac: "Waiting for Studio"
    ),
    Said(
      { ViewerWords.allowBody("Studio", here: $0) },
      "Studio is asking the person there to let this iPad in.",
      iPhone: "Studio is asking the person there to let this iPhone in.",
      onMac: "Someone at Studio needs to click Allow."
    ),
    Said(
      { ViewerWords.notAllowed("Studio", here: $0) },
      "Studio didn't allow this iPad",
      iPhone: "Studio didn't allow this iPhone",
      onMac: "Studio didn't allow this Mac"
    ),
    Said(
      { ViewerWords.scannedCantReach("Studio", here: $0) },
      "Make sure this iPad is on Studio's network, or that Tailscale is on here and on Studio.",
      iPhone: "Make sure this iPhone is on Studio's network, or that Tailscale is on here and on Studio."
    ),
    Said(
      { ViewerWords.newerThereBody("Studio", here: $0) },
      "Studio has a newer Echo. Once Echo here is updated, open Studio again.",
      iPhone: "Studio has a newer Echo. Once Echo here is updated, open Studio again.",
      onMac: "Studio has a newer Echo than this Mac. Download the update, then try again."
    ),
    Said(
      { ViewerWords.newerThere("Studio", here: $0) },
      "Update Echo on this iPad",
      iPhone: "Update Echo on this iPhone",
      onMac: "Update Echo to open Studio"
    ),
    Said(
      { ViewerWords.getUpdate($0) },
      "Open TestFlight",
      iPhone: "Open TestFlight",
      onMac: "Download Update"
    ),
    Said(
      { ViewerWords.olderThereBody("Studio", here: $0) },
      "Studio has an older Echo than this iPad. Update it there, then try again.",
      iPhone: "Studio has an older Echo than this iPhone. Update it there, then try again.",
      onMac: "Studio has an older Echo than this Mac. Update it there, then try again."
    ),
    Said(
      { ViewerWords.cantDecode("Studio", here: $0) },
      "This iPad can't show Studio's picture",
      iPhone: "This iPhone can't show Studio's picture",
      onMac: "This Mac can't show Studio's picture"
    ),
    Said(
      { ViewerWords.cantDecodeHelp($0) },
      "If it keeps failing, restart this iPad.",
      iPhone: "If it keeps failing, restart this iPhone.",
      onMac: "If it keeps failing, restart this Mac."
    ),
    Said(
      { ViewerWords.cantDrawTitle($0) },
      "This iPad can't draw other screens",
      iPhone: "This iPhone can't draw other screens",
      onMac: "This Mac can't draw other screens"
    ),
    Said(
      { ViewerWords.checkCode("Studio", here: $0) },
      "Does Studio show this code?",
      iPhone: "Does Studio show this code?",
      onMac: "Check the code on Studio"
    ),
    Said(
      { ViewerWords.checkCodeBody("Studio", here: $0) },
      "Tap They Match, then click Allow on Studio.",
      iPhone: "Tap They Match, then click Allow on Studio.",
      onMac: "If Studio shows the same code, click They Match, then Allow on Studio."
    ),
    Said(
      { ViewerWords.codesDifferBody("Studio", here: $0) },
      "The codes didn't match, so this iPad didn't connect. That Mac may not be Studio.",
      iPhone: "The codes didn't match, so this iPhone didn't connect. That Mac may not be Studio.",
      onMac:
        "The codes didn't match, so this Mac didn't connect. If they differ again, the Mac at that address may not be Studio."
    ),
    Said(
      { ViewerWords.stoppedBody("Studio", here: $0) },
      "You can open it again while Studio is shared.",
      iPhone: "You can open it again while Studio is shared.",
      onMac: "It was stopped on Studio. You can open it again while it's shared."
    ),
    Said(
      { ViewerWords.noPictureBody("Studio", here: $0) },
      "Someone on Studio needs to turn on Screen Recording for Echo. Echo picks up by itself.",
      iPhone: "Someone on Studio needs to turn on Screen Recording for Echo. Echo picks up by itself.",
      onMac: "Someone on Studio needs to turn on Screen Recording for Echo. This window picks up by itself."
    ),
    Said(
      { ViewerWords.reopeningBody($0) },
      "Screen Recording is on. The picture comes as soon as Echo is back.",
      iPhone: "Screen Recording is on. The picture comes as soon as Echo is back.",
      onMac: "Screen Recording is on. This window reconnects as soon as Echo is back."
    ),
    Said(
      { ViewerWords.pictureStopped("Studio", here: $0) },
      "The picture stopped",
      iPhone: "The picture stopped",
      onMac: "The picture stopped on Studio"
    ),
    Said(
      { ViewerWords.pictureStoppedBody("Studio", here: $0) },
      "Something went wrong on Studio.",
      iPhone: "Something went wrong on Studio.",
      onMac: "Something went wrong on Studio's side."
    ),
    Said(
      { ViewerWords.pictureStoppedHelp("Studio", here: $0) },
      "If it keeps stopping, quit and reopen Echo there.",
      iPhone: "If it keeps stopping, quit and reopen Echo there.",
      onMac: "If it keeps stopping, quit and reopen Echo on Studio."
    ),
  ]

  // A Mac shows these only once it gives what it saves, and then says them of itself.
  private let saving: [Said] = [
    Said({ ViewerWords.savingReason(.lowPowerMode, here: $0) }, "Low Power Mode is on", iPhone: "Low Power Mode is on"),
    Said({ ViewerWords.savingReason(.lowDataMode, here: $0) }, "Low Data Mode is on", iPhone: "Low Data Mode is on"),
    Said(
      { ViewerWords.savingReason(.warm, here: $0) },
      "This iPad is warm",
      iPhone: "This iPhone is warm",
      onMac: "This Mac is warm"
    ),
    Said(
      { ViewerWords.savingReason(.hot, here: $0) },
      "This iPad is hot",
      iPhone: "This iPhone is hot",
      onMac: "This Mac is hot"
    ),
    Said(
      { ViewerWords.savingScreen("Studio", here: $0) },
      "This iPad's screen may sleep sooner while Studio's screen is still.",
      iPhone: "This iPhone's screen may sleep sooner while Studio's screen is still.",
      onMac: "This Mac's screen may sleep sooner while Studio's screen is still."
    ),
    Said(
      { ViewerWords.savingNote(.warm, name: "Studio", here: $0) },
      "This iPad is warm. Studio's picture is slower until it cools.",
      iPhone: "This iPhone is warm. Studio's picture is slower until it cools.",
      onMac: "This Mac is warm. Studio's picture is slower until it cools."
    ),
    Said(
      { ViewerWords.savingNote(.hot, name: "Studio", here: $0) },
      "This iPad is hot. Studio's picture is slower until it cools.",
      iPhone: "This iPhone is hot. Studio's picture is slower until it cools.",
      onMac: "This Mac is hot. Studio's picture is slower until it cools."
    ),
  ]

  private let macsAndSettings: [Said] = [
    Said(
      { MacWords.asksToAllow("Studio", here: $0) },
      "Opening it asks Studio to allow this iPad.",
      iPhone: "Opening it asks Studio to allow this iPhone.",
      onMac: "Opening it asks Studio to allow this Mac."
    ),
    Said(
      { MacWords.asksToAllowThere("Studio", here: $0) },
      "Opening it asks Studio to allow this iPad. Click Allow on Studio when you're there.",
      iPhone: "Opening it asks Studio to allow this iPhone. Click Allow on Studio when you're there.",
      onMac: "Opening it asks Studio to allow this Mac. Click Allow on Studio when you're there."
    ),
    Said(
      { MacWords.notOpened($0) },
      "Not opened from this iPad yet",
      iPhone: "Not opened from this iPhone yet",
      onMac: "Not opened from this Mac yet"
    ),
    Said(
      { MacEditorWords.onlyHere($0) },
      "Only this iPad uses this name.",
      iPhone: "Only this iPhone uses this name.",
      onMac: "Only this Mac uses this name."
    ),
    Said(
      { ShortcutWords.refused(.needsModifier, keys: "A", here: $0) },
      "A needs ⌘, ⌃ or ⌥, so every other key still goes to the other Mac.",
      iPhone: "A needs ⌘, ⌃ or ⌥, so every other key still goes to the other Mac."
    ),
    Said(
      { ShortcutWords.refused(.echoUses, keys: "⌘,", here: $0) },
      "Echo's menus use ⌘,.",
      iPhone: "Echo's menus use ⌘,."
    ),
  ]

  @Test("every sentence that names the device says each device's own, letter for letter")
  func eachDeviceSaysItsOwn() {
    for said in visit + saving + macsAndSettings {
      #expect(said.sentence(.mac) == said.mac)
      #expect(said.sentence(.iPad) == said.iPad)
      #expect(said.sentence(.iPhone) == said.iPhone)
    }
  }

  @Test("a sentence only a device in the hand says names the device itself, and an iPad on a Mac")
  func inHand() {
    #expect([Here.mac, .iPad, .iPhone].map(\.inHand) == [.iPad, .iPad, .iPhone])
  }

  @Test("a shortcut the system keeps names each device's own system")
  func systemNamed() {
    let said = [Here.mac, .iPad, .iPhone].map { ShortcutWords.refused(.systemKeeps, keys: "⌘Tab", here: $0) }
    #expect(
      said == ["macOS keeps ⌘Tab for itself.", "iPadOS keeps ⌘Tab for itself.", "iOS keeps ⌘Tab for itself."]
    )
  }
}
