import CoreGraphics
import EchoFront
import EchoTestSupport
import Foundation
import Testing

@testable import EchoMobile

@MainActor
struct MobilePreferencesTests {
  @Test("the preferences keep the visit left across launches, and forget it once it is let go")
  func keepsLeft() throws {
    let suite = try TestDefaults()
    let defaults = suite.defaults
    let visit = StageLeft(
      choiceID: "studio.local",
      scale: .actual,
      at: Date(timeIntervalSinceReferenceDate: 786_000_000)
    )
    MobilePreferences(defaults, kind: .iPad).left = visit
    #expect(MobilePreferences(defaults, kind: .iPad).left == visit)
    MobilePreferences(defaults, kind: .iPad).left = nil
    #expect(MobilePreferences(defaults, kind: .iPad).left == nil)
  }

  @Test("the tracking speed is the standard until set, kept across launches, and one kept past an end reads as it")
  func keepsTrackingSpeed() throws {
    let suite = try TestDefaults()
    let defaults = suite.defaults
    #expect(MobilePreferences(defaults, kind: .iPhone).trackingSpeed == .standard)
    MobilePreferences(defaults, kind: .iPhone).trackingSpeed = .faster
    #expect(MobilePreferences(defaults, kind: .iPhone).trackingSpeed == .faster)
    defaults.set(9, forKey: "trackingSpeed")
    #expect(MobilePreferences(defaults, kind: .iPhone).trackingSpeed == .fastest)
  }

  @Test("what is kept for the Macs reads the same with no window as the window keeps it, and nothing until then")
  func keptMacs() throws {
    let suite = try TestDefaults()
    let defaults = suite.defaults
    #expect(MobilePreferences.keptMacs(in: defaults).looks == MacLooks())
    #expect(MobilePreferences.keptMacs(in: defaults).lastOpened.isEmpty)
    let preferences = MobilePreferences(defaults, kind: .iPad)
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk", icon: .iMac), for: "key c3R1ZGlv")
    preferences.macLooks = looks
    let opened = Date(timeIntervalSinceReferenceDate: 786_000_000)
    preferences.lastOpened["key c3R1ZGlv"] = opened
    let kept = MobilePreferences.keptMacs(in: defaults)
    #expect(kept.looks == looks)
    #expect(kept.lastOpened == ["key c3R1ZGlv": opened])
  }

  @Test("the keys row is the standard one until the person arranges it, and their row and shortcuts are kept")
  func keepsKeyRow() throws {
    let suite = try TestDefaults()
    let defaults = suite.defaults
    let first = MobilePreferences(defaults, kind: .iPad)
    #expect(first.keyRow.row == KeyRowCatalog.standard)
    #expect(!first.keyRowNudged)
    let shortcut = RowShortcut(id: "a", name: "Word Left", modifiers: .option, key: .left)
    let row = KeyRowArrangement(left: [.escape], middle: [.shortcut("a"), .space], more: [.tab], arrows: false)
    first.keyRow = KeyRowChoice(arrangement: row, shortcuts: [shortcut])
    first.keyRowNudged = true
    let again = MobilePreferences(defaults, kind: .iPad)
    #expect(again.keyRow.row == row)
    #expect(again.keyRow.shortcuts == [shortcut])
    #expect(again.keyRowNudged)
    #expect(again.keyboard.shortcuts == [shortcut])
  }

  @Test("the control shortcut is ⌘/ and ⌥Tab is remapped until the person changes them, and both are kept")
  func keepsKeys() throws {
    let suite = try TestDefaults()
    let defaults = suite.defaults
    let first = MobilePreferences(defaults, kind: .iPad)
    #expect(first.controlShortcut == .standard)
    #expect(first.remaps)
    let picked = ControlShortcut(keyCode: KeyCode.c, character: "c", modifiers: [.control, .option])
    first.controlShortcut = picked
    first.remaps = false
    first.switchHints = 2
    let again = MobilePreferences(defaults, kind: .iPad)
    #expect(again.controlShortcut == picked)
    #expect(!again.remaps)
    #expect(again.switchHints == 2)
  }

  @Test("Save Energy is on until the person turns it off, and is kept")
  func keepsSaveEnergy() throws {
    let suite = try TestDefaults()
    let first = MobilePreferences(suite.defaults, kind: .iPad)
    #expect(first.saveEnergy)
    first.saveEnergy = false
    #expect(!MobilePreferences(suite.defaults, kind: .iPad).saveEnergy)
  }

  @Test("haptics and ⌘. as Esc are on until the person changes them, all kept")
  func keepsKeyboard() throws {
    let suite = try TestDefaults()
    let defaults = suite.defaults
    let first = MobilePreferences(defaults, kind: .iPad)
    #expect(first.haptics)
    #expect(first.periodEscapes)
    first.haptics = false
    first.periodEscapes = false
    let again = MobilePreferences(defaults, kind: .iPad)
    #expect(!again.haptics)
    #expect(!again.periodEscapes)
    #expect(!again.keyboard.periodEscapes)
  }

  @Test("zoom to type is on until the person turns it off, which is kept")
  func keepsZoomToType() throws {
    let suite = try TestDefaults()
    let defaults = suite.defaults
    let first = MobilePreferences(defaults, kind: .iPhone)
    #expect(first.zoomsToType)
    first.zoomsToType = false
    #expect(!MobilePreferences(defaults, kind: .iPhone).zoomsToType)
  }

  @Test("zoom to type is on for a device that kept its choices before there was a switch for it")
  func zoomToTypeOnForEarlierChoices() throws {
    let suite = try TestDefaults()
    let defaults = suite.defaults
    defaults.set(1.5, forKey: "typingZoom")
    defaults.set(false, forKey: "haptics")
    let preferences = MobilePreferences(defaults, kind: .iPad)
    #expect(preferences.zoomsToType)
    #expect(preferences.typingZoom == 1.5)
  }

  @Test("the key that swipes on a trackpad is ⌃ until the person chooses another, and that is kept")
  func keepsSwipeKey() throws {
    let suite = try TestDefaults()
    let first = MobilePreferences(suite.defaults, kind: .iPad)
    #expect(first.keyboard.swipeKey == .control)
    first.swipeKey = .off
    #expect(MobilePreferences(suite.defaults, kind: .iPad).keyboard.swipeKey == .off)
  }

  @Test("a key repeat an earlier Echo kept here, however it reads, is ignored and changes no other choice")
  func oldKeyRepeatIgnored() throws {
    let suite = try TestDefaults()
    let defaults = suite.defaults
    let fresh = MobilePreferences(defaults, kind: .iPad).keyboard
    defaults.set(225_000_000, forKey: "repeatDelay")
    defaults.set("fast", forKey: "repeatInterval")
    #expect(MobilePreferences(defaults, kind: .iPad).keyboard == fresh)
  }

  @Test("the tip about pasting from the keys row has shown no times until it does, and that is kept")
  func keepsPasteTips() throws {
    let suite = try TestDefaults()
    let first = MobilePreferences(suite.defaults, kind: .iPad)
    #expect(first.pasteTips == 0)
    first.pasteTips = 1
    #expect(MobilePreferences(suite.defaults, kind: .iPad).pasteTips == 1)
  }

  @Test("how fingers point is kept for each Mac the person picked it on")
  func keepsPointing() throws {
    let suite = try TestDefaults()
    let first = MobilePreferences(suite.defaults, kind: .iPad)
    #expect(first.pointing.isEmpty)
    first.pointing["studio"] = .trackpad
    #expect(MobilePreferences(suite.defaults, kind: .iPad).pointing == ["studio": .trackpad])
  }

  @Test("fingers point on a Mac with no pick as a trackpad until the person chooses a way, which is kept")
  func keepsPointingDefault() throws {
    let suite = try TestDefaults()
    let first = MobilePreferences(suite.defaults, kind: .iPad)
    #expect(first.pointingDefault == .trackpad)
    first.pointingDefault = nil
    #expect(MobilePreferences(suite.defaults, kind: .iPad).pointingDefault == nil)
    first.pointingDefault = .touch
    #expect(MobilePreferences(suite.defaults, kind: .iPad).pointingDefault == .touch)
  }

  @Test("Show Keys is Automatically until the person chooses, keeps Never, and reads the switch it once was")
  func keepsShowKeys() throws {
    let suite = try TestDefaults()
    let first = MobilePreferences(suite.defaults, kind: .iPad)
    #expect(first.showKeys == .automatically)
    first.showKeys = .never
    #expect(MobilePreferences(suite.defaults, kind: .iPad).showKeys == .never)
    suite.defaults.set(true, forKey: "showsKeys")
    #expect(MobilePreferences(suite.defaults, kind: .iPad).showKeys == .always)
    suite.defaults.set(false, forKey: "showsKeys")
    #expect(MobilePreferences(suite.defaults, kind: .iPad).showKeys == .automatically)
  }

  @Test("a name and icon chosen for a Mac are kept, beside this iPad's own name")
  func keepsMacLooks() throws {
    let suite = try TestDefaults()
    let first = MobilePreferences(suite.defaults, kind: .iPad)
    first.name = "Maya's iPad"
    first.macLooks.keep(MacLook(name: "Desk", icon: .iMac), for: "key AAAA")
    let again = MobilePreferences(suite.defaults, kind: .iPad)
    #expect(again.looks.look("key AAAA") == MacLook(name: "Desk", icon: .iMac))
    #expect(again.looks.thisDevice == MacLook(name: "Maya's iPad", icon: .iPad))
  }

  @Test("a kept zoom is read back per Mac and display")
  func keepsZooms() throws {
    let suite = try TestDefaults()
    let first = MobilePreferences(suite.defaults, kind: .iPhone)
    let kept = KeptZoom(zoom: 1.5, middle: CGPoint(x: 0.25, y: 0.75))
    first.zooms["key AAAA", default: [:]]["2"] = kept
    let again = MobilePreferences(suite.defaults, kind: .iPhone)
    #expect(again.zooms["key AAAA"]?["2"] == kept)
    #expect(again.zooms["key AAAA"]?["1"] == nil)
  }

  @Test("the gesture tip is kept as shown once it has shown")
  func keepsGestureTip() throws {
    let suite = try TestDefaults()
    let first = MobilePreferences(suite.defaults, kind: .iPad)
    #expect(!first.gestureTipShown)
    first.gestureTipShown = true
    #expect(MobilePreferences(suite.defaults, kind: .iPad).gestureTipShown)
  }

  @Test("the trackpad's lesson is kept as done once it is, so it shows once unless asked for again")
  func keepsTrackpadLesson() throws {
    let suite = try TestDefaults()
    let first = MobilePreferences(suite.defaults, kind: .iPhone)
    #expect(!first.trackpadLessonDone)
    first.trackpadLessonDone = true
    #expect(MobilePreferences(suite.defaults, kind: .iPhone).trackpadLessonDone)
  }

  @Test("a trackpad's first-use card put away before the lesson came doesn't stand for the lesson")
  func oldCardDoesntSkipTheLesson() throws {
    let suite = try TestDefaults()
    suite.defaults.set(true, forKey: "trackpadTipRead")
    #expect(!MobilePreferences(suite.defaults, kind: .iPhone).trackpadLessonDone)
  }

  @Test("a kept shortcut that iPadOS keeps reads as ⌘/")
  func refusedReadsAsStandard() throws {
    let suite = try TestDefaults()
    let defaults = suite.defaults
    MobilePreferences(defaults, kind: .iPad).controlShortcut = ControlShortcut(
      keyCode: KeyCode.tab,
      character: "\t",
      modifiers: .command
    )
    #expect(MobilePreferences(defaults, kind: .iPad).controlShortcut == .standard)
  }
}
