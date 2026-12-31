import CoreGraphics
import EchoFront
import EchoTestSupport
import Foundation
import Testing

@testable import EchoMobile

@MainActor
struct MobilePreferencesTests {
  let suite: TestDefaults

  var defaults: UserDefaults { suite.defaults }

  init() throws {
    suite = try TestDefaults()
  }

  @Test("the preferences keep the visit left across launches, and forget it once it is let go")
  func keepsLeft() throws {
    let visit = StageLeft(
      choiceID: "studio.local",
      scale: .actual,
      at: Date(timeIntervalSinceReferenceDate: 786_000_000)
    )
    MobilePreferences(.live(defaults), kind: .iPad).left = visit
    #expect(MobilePreferences(.live(defaults), kind: .iPad).left == visit)
    MobilePreferences(.live(defaults), kind: .iPad).left = nil
    #expect(MobilePreferences(.live(defaults), kind: .iPad).left == nil)
  }

  @Test("the tracking speed is the standard until set, kept across launches, and one kept past an end reads as it")
  func keepsTrackingSpeed() throws {
    #expect(MobilePreferences(.live(defaults), kind: .iPhone).trackingSpeed == .standard)
    MobilePreferences(.live(defaults), kind: .iPhone).trackingSpeed = .faster
    #expect(MobilePreferences(.live(defaults), kind: .iPhone).trackingSpeed == .faster)
    defaults.set(9, forKey: "trackingSpeed")
    #expect(MobilePreferences(.live(defaults), kind: .iPhone).trackingSpeed == .fastest)
  }

  @Test("talking to type is at the standard size in the person's first language until they choose, and both are kept")
  func keepsTalk() throws {
    #expect(MobilePreferences(.live(defaults), kind: .iPhone).talk == TalkChoice())
    let chosen = TalkChoice(size: .largest, language: "nb-NO")
    MobilePreferences(.live(defaults), kind: .iPhone).talk = chosen
    #expect(MobilePreferences(.live(defaults), kind: .iPhone).talk == chosen)
    MobilePreferences(.live(defaults), kind: .iPhone).talk.language = nil
    #expect(MobilePreferences(.live(defaults), kind: .iPhone).talk == TalkChoice(size: .largest))
  }

  @Test("the keys row is the standard one until the person arranges it, and their row and shortcuts are kept")
  func keepsKeyRow() throws {
    let first = MobilePreferences(.live(defaults), kind: .iPad)
    #expect(first.keyRow.row == KeyRowCatalog.standard)
    #expect(!first.keyRowNudged && !first.arrowsKnown)
    let shortcut = RowShortcut(id: "a", name: "Word Left", modifiers: .option, key: .left)
    let row = KeyRowArrangement(
      left: [.escape, .palette],
      middle: [.shortcut("a"), .space],
      more: [.tab],
      arrows: false
    )
    first.keyRow = KeyRowChoice(arrangement: row, shortcuts: [shortcut])
    first.keyRowNudged = true
    first.arrowsKnown = true
    let again = MobilePreferences(.live(defaults), kind: .iPad)
    #expect(again.keyRow.row == row)
    #expect(again.keyRow.shortcuts == [shortcut])
    #expect(again.keyRowNudged && again.arrowsKnown)
    #expect(again.keyboard.shortcuts == [shortcut])
  }

  @Test("the control shortcut is ⌘/ and ⌥Tab is remapped until the person changes them, and both are kept")
  func keepsKeys() throws {
    let first = MobilePreferences(.live(defaults), kind: .iPad)
    #expect(first.controlShortcut == .standard)
    #expect(first.remaps)
    let picked = ControlShortcut(keyCode: KeyCode.c, character: "c", modifiers: [.control, .option])
    first.controlShortcut = picked
    first.remaps = false
    first.switchHints = 2
    let again = MobilePreferences(.live(defaults), kind: .iPad)
    #expect(again.controlShortcut == picked)
    #expect(!again.remaps)
    #expect(again.switchHints == 2)
  }

  @Test("Save Energy is on until the person turns it off, and is kept")
  func keepsSaveEnergy() throws {
    let first = MobilePreferences(.live(defaults), kind: .iPad)
    #expect(first.saveEnergy)
    first.saveEnergy = false
    #expect(!MobilePreferences(.live(defaults), kind: .iPad).saveEnergy)
  }

  @Test("haptics and ⌘. as Esc are on until the person changes them, all kept")
  func keepsKeyboard() throws {
    let first = MobilePreferences(.live(defaults), kind: .iPad)
    #expect(first.haptics)
    #expect(first.periodEscapes)
    first.haptics = false
    first.periodEscapes = false
    let again = MobilePreferences(.live(defaults), kind: .iPad)
    #expect(!again.haptics)
    #expect(!again.periodEscapes)
    #expect(!again.keyboard.periodEscapes)
  }

  @Test("zoom to type is on until the person turns it off, which is kept")
  func keepsZoomToType() throws {
    let first = MobilePreferences(.live(defaults), kind: .iPhone)
    #expect(first.zoomsToType)
    first.zoomsToType = false
    #expect(!MobilePreferences(.live(defaults), kind: .iPhone).zoomsToType)
  }

  @Test("line typing is off until the person turns it on, also where a Mac was last left in Line, and is kept")
  func keepsLineTyping() throws {
    defaults.set(["studio.local"], forKey: "typingLines")
    let first = MobilePreferences(.live(defaults), kind: .iPhone)
    #expect(!first.lineTyping)
    #expect(first.lines == ["studio.local"])
    first.lineTyping = true
    #expect(MobilePreferences(.live(defaults), kind: .iPhone).lineTyping)
  }

  @Test("zoom to type is on for a device that kept its choices before there was a switch for it")
  func zoomToTypeOnForEarlierChoices() throws {
    defaults.set(1.5, forKey: "typingZoom")
    defaults.set(false, forKey: "haptics")
    let preferences = MobilePreferences(.live(defaults), kind: .iPad)
    #expect(preferences.zoomsToType)
    #expect(preferences.typingZoom == 1.5)
  }

  @Test("the key that swipes on a trackpad is ⌃ until the person chooses another, and that is kept")
  func keepsSwipeKey() throws {
    let first = MobilePreferences(.live(defaults), kind: .iPad)
    #expect(first.keyboard.swipeKey == .control)
    first.swipeKey = .off
    #expect(MobilePreferences(.live(defaults), kind: .iPad).keyboard.swipeKey == .off)
  }

  @Test("the tip about pasting from the keys row has shown no times until it does, and that is kept")
  func keepsPasteTips() throws {
    let first = MobilePreferences(.live(defaults), kind: .iPad)
    #expect(first.pasteTips == 0)
    first.pasteTips = 1
    #expect(MobilePreferences(.live(defaults), kind: .iPad).pasteTips == 1)
  }

  @Test("how fingers point is kept for each Mac the person picked it on")
  func keepsPointing() throws {
    let first = MobilePreferences(.live(defaults), kind: .iPad)
    #expect(first.pointing.isEmpty)
    first.pointing["studio"] = .trackpad
    #expect(MobilePreferences(.live(defaults), kind: .iPad).pointing == ["studio": .trackpad])
  }

  @Test("fingers point on a Mac with no pick as a trackpad until the person chooses a way, which is kept")
  func keepsPointingDefault() throws {
    let first = MobilePreferences(.live(defaults), kind: .iPad)
    #expect(first.pointingDefault == .trackpad)
    first.pointingDefault = nil
    #expect(MobilePreferences(.live(defaults), kind: .iPad).pointingDefault == nil)
    first.pointingDefault = .touch
    #expect(MobilePreferences(.live(defaults), kind: .iPad).pointingDefault == .touch)
  }

  @Test("Show Keys is Automatically until the person chooses, keeps Never, and reads the switch it once was")
  func keepsShowKeys() throws {
    let first = MobilePreferences(.live(defaults), kind: .iPad)
    #expect(first.showKeys == .automatically)
    first.showKeys = .never
    #expect(MobilePreferences(.live(defaults), kind: .iPad).showKeys == .never)
    defaults.set(true, forKey: "showsKeys")
    #expect(MobilePreferences(.live(defaults), kind: .iPad).showKeys == .always)
    defaults.set(false, forKey: "showsKeys")
    #expect(MobilePreferences(.live(defaults), kind: .iPad).showKeys == .automatically)
  }

  @Test("how the windows show, and whether the picture goes to one tapped, are kept")
  func keepsWindowCard() throws {
    let first = MobilePreferences(.live(defaults), kind: .iPhone)
    #expect(first.windowCard == WindowCardChoice() && first.windowCard.zooms)
    first.windowCard = WindowCardChoice(look: .names, zooms: false)
    #expect(MobilePreferences(.live(defaults), kind: .iPhone).windowCard == first.windowCard)
  }

  @Test("a name and icon chosen for a Mac are kept, beside this iPad's own name")
  func keepsMacLooks() throws {
    let first = MobilePreferences(.live(defaults), kind: .iPad)
    first.name = "Maya’s iPad"
    first.macLooks.keep(MacLook(name: "Desk", icon: .iMac), for: "key AAAA")
    let again = MobilePreferences(.live(defaults), kind: .iPad)
    #expect(again.looks.look("key AAAA") == MacLook(name: "Desk", icon: .iMac))
    #expect(again.looks.thisDevice == MacLook(name: "Maya’s iPad", icon: .iPad))
  }

  @Test("a kept zoom is read back per Mac and display")
  func keepsZooms() throws {
    let first = MobilePreferences(.live(defaults), kind: .iPhone)
    let kept = KeptZoom(zoom: 1.5, middle: CGPoint(x: 0.25, y: 0.75))
    first.zooms["key AAAA", default: [:]]["2"] = kept
    let again = MobilePreferences(.live(defaults), kind: .iPhone)
    #expect(again.zooms["key AAAA"]?["2"] == kept)
    #expect(again.zooms["key AAAA"]?["1"] == nil)
  }

  @Test("the gesture tip is kept as shown once it has shown")
  func keepsGestureTip() throws {
    let first = MobilePreferences(.live(defaults), kind: .iPad)
    #expect(!first.gestureTipShown)
    first.gestureTipShown = true
    #expect(MobilePreferences(.live(defaults), kind: .iPad).gestureTipShown)
  }

  @Test("the trackpad's lesson is kept as done once it is, so it shows once unless asked for again")
  func keepsTrackpadLesson() throws {
    let first = MobilePreferences(.live(defaults), kind: .iPhone)
    #expect(!first.trackpadLessonDone)
    first.trackpadLessonDone = true
    #expect(MobilePreferences(.live(defaults), kind: .iPhone).trackpadLessonDone)
  }

  @Test("a kept shortcut that iPadOS keeps reads as ⌘/")
  func refusedReadsAsStandard() throws {
    MobilePreferences(.live(defaults), kind: .iPad).controlShortcut = ControlShortcut(
      keyCode: KeyCode.tab,
      character: "\t",
      modifiers: .command
    )
    #expect(MobilePreferences(.live(defaults), kind: .iPad).controlShortcut == .standard)
  }
}
