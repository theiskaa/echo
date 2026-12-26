import EchoFront
import EchoFrontTestSupport
import EchoTestSupport
import EchoUI
import Foundation
import Testing

@testable import EchoMac

@MainActor
struct PreferencesTests {
  @Test("choices and names are kept, and a first launch starts with control, shortcuts and update checks on, stats off")
  func preferencesKept() throws {
    let defaults = PreferenceStore.inMemory()
    let first = Preferences(defaults)
    #expect(first.newMacsControl)
    #expect(first.systemShortcuts)
    #expect(!first.showStats)
    #expect(!first.pairAgain)
    #expect(!first.listLost)
    #expect(first.checksForUpdates)
    first.checksForUpdates = false
    first.showStats = true
    first.pairAgain = true
    first.listLost = true
    first.noteAsked(.accessibility)
    first.looks.thisDevice = MacLook(name: "Desk", icon: .iMac)
    let again = Preferences(defaults)
    #expect(again.looks.thisDevice == MacLook(name: "Desk", icon: .iMac))
    #expect(again.showStats)
    #expect(again.pairAgain)
    #expect(again.listLost)
    #expect(again.asked == [.accessibility])
    #expect(!again.checksForUpdates)
  }

  @Test("Save Energy is on at the first launch, and turned off it stays off")
  func saveEnergyKept() {
    let defaults = PreferenceStore.inMemory()
    let first = Preferences(defaults)
    #expect(first.saveEnergy)
    #expect(first.values.saveEnergy)
    first.saveEnergy = false
    #expect(!Preferences(defaults).saveEnergy)
    first.apply(.saveEnergy(true))
    #expect(Preferences(defaults).saveEnergy)
  }

  @Test("Zoom to Type is off at the first launch, and turned on it stays on")
  func zoomToTypeKept() {
    let defaults = PreferenceStore.inMemory()
    let first = Preferences(defaults)
    #expect(!first.zoomsToType)
    #expect(!first.values.zoomsToType)
    first.zoomsToType = true
    #expect(Preferences(defaults).zoomsToType)
  }

  @Test("the status color is macOS's at first, kept once chosen, and macOS's again when the one kept isn't known")
  func statusColorKept() {
    let defaults = PreferenceStore.inMemory()
    let first = Preferences(defaults)
    #expect(first.values.statusColor == .system)
    first.statusColor = .purple
    #expect(Preferences(defaults).values.statusColor == .purple)
    defaults.set("teal", forKey: "statusColor")
    #expect(Preferences(defaults).statusColor == .system)
  }

  @Test("the guide's mark is kept across launches until cleared")
  func guideMarkKept() throws {
    let defaults = PreferenceStore.inMemory()
    let mark = GuideMark(
      permission: .screenRecording,
      origin: .introduction,
      dropped: true,
      stale: true,
      at: Date(timeIntervalSinceReferenceDate: 1000)
    )
    let first = Preferences(defaults)
    #expect(first.guideMark == nil)
    first.guideMark = mark
    #expect(Preferences(defaults).guideMark == mark)
    first.guideMark = nil
    #expect(Preferences(defaults).guideMark == nil)
  }

  @Test("the control shortcut is ⌘Esc at first, kept once chosen, and ⌘Esc again when the one kept is refused")
  func controlShortcutKept() throws {
    let defaults = PreferenceStore.inMemory()
    let first = Preferences(defaults)
    #expect(first.controlShortcut == .standard)
    let chosen = ControlShortcut(keyCode: 8, character: "c", modifiers: [.control, .option])
    first.controlShortcut = chosen
    #expect(Preferences(defaults).controlShortcut == chosen)
    first.controlShortcut = ControlShortcut(keyCode: 48, character: "\t", modifiers: .command)
    #expect(Preferences(defaults).controlShortcut == .standard)
  }

  @Test("names and icons kept by another version that no longer read are dropped, and each Mac shows its own")
  func unreadableLooks() throws {
    let defaults = PreferenceStore.inMemory()
    defaults.set(Data("[1, 2]".utf8), forKey: "macLooks")
    #expect(Preferences(defaults).looks == MacLooks())
  }

  @Test("sharing reads as chosen only once the person said so, never by what an update wrote of it")
  func sharingChosen() {
    let defaults = PreferenceStore.inMemory()
    defaults.set(true, forKey: "shareThisMac")
    let updated = Preferences(defaults)
    updated.readAgain()
    #expect(updated.shareThisMac)
    #expect(!updated.sharingChosen)
    EchoController.keyless(updated)
      .send(.share(false))
    #expect(Preferences(defaults).sharingChosen)
  }

  @Test("choices the user defaults can't give back, as when macOS turns Echo away at launch, are read from their file")
  func unreadableDefaults() throws {
    let defaults = PreferenceStore.inMemory()
    let saved = try Self.saved(["shareThisMac": true, "setupDone": true])
    let preferences = Preferences(defaults, saved: saved)
    #expect(preferences.shareThisMac)
    #expect(preferences.shared.introduction.standing == .done)
    #expect(!preferences.choicesUnread)
  }

  @Test("the file is left alone while the user defaults give back what it holds")
  func readableDefaults() throws {
    let defaults = PreferenceStore.inMemory()
    defaults.set(false, forKey: "shareThisMac")
    let saved = try Self.saved(["shareThisMac": true, "setupDone": true])
    let preferences = Preferences(defaults, saved: saved)
    #expect(!preferences.shareThisMac)
    #expect(preferences.shared.introduction.standing == .reading)
  }

  @Test("a file that can't be read, while the user defaults give back nothing, is said, and no file is a first launch")
  func unreadableFile() throws {
    let saved = try Self.saved(["shareThisMac": true])
    try Data("not a list".utf8)
      .write(to: saved)
    #expect(Preferences(PreferenceStore.inMemory(), saved: saved).choicesUnread)
    try FileManager.default.removeItem(at: saved)
    let first = Preferences(PreferenceStore.inMemory(), saved: saved)
    #expect(!first.choicesUnread)
    #expect(!first.shareThisMac)
  }

  // The file macOS would keep the choices in, holding `values`, in a folder of the test's own.
  static func saved(_ values: [String: Any]) throws -> URL {
    let folder = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let file = folder.appending(path: "choices")
      .appendingPathExtension("plist")
    try PropertyListSerialization.data(fromPropertyList: values, format: .binary, options: 0)
      .write(to: file)
    return file
  }
}
