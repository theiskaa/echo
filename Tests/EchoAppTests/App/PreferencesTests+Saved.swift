import EchoFront
import EchoFrontTestSupport
import EchoTestSupport
import EchoUI
import Foundation
import Testing

@testable import EchoApp

extension PreferencesTests {
  @Test("the choices both front ends keep, as an earlier build saved them, read back on the Mac")
  func savedChoicesReadBack() throws {
    let suite = try TestDefaults()
    SavedPreferences.write(into: suite.defaults, saveEnergy: false, zoomsToType: true)
    let preferences = Preferences(.live(suite.defaults))
    #expect(!preferences.saveEnergy)
    #expect(preferences.zoomsToType)
    #expect(preferences.controlShortcut == Self.savedShortcut)
    #expect(preferences.looks == Self.savedLooks)
    #expect(preferences.lastOpened == Self.savedOpened)
  }

  @Test("the choices both front ends keep are written on the Mac under the keys and in the form an earlier build used")
  func savedChoicesWritten() throws {
    let suite = try TestDefaults()
    let preferences = Preferences(.live(suite.defaults))
    preferences.saveEnergy = false
    preferences.zoomsToType = true
    preferences.controlShortcut = Self.savedShortcut
    preferences.looks = Self.savedLooks
    preferences.lastOpened = Self.savedOpened
    #expect(SavedPreferences.differences(in: suite, saveEnergy: false, zoomsToType: true) == [])
  }

  @Test("the choices both front ends keep are read from their file when the user defaults give back nothing")
  func savedChoicesFromFile() throws {
    let saved = try Self.saved([
      "saveEnergy": false, "zoomsToType": true, "controlShortcut": SavedPreferences.controlShortcut,
      "macLooks": SavedPreferences.macLooks, "lastOpened": SavedPreferences.lastOpened,
    ])
    defer { try? FileManager.default.removeItem(at: saved.deletingLastPathComponent()) }
    let preferences = Preferences(PreferenceStore.inMemory(), saved: saved)
    #expect(!preferences.saveEnergy)
    #expect(preferences.zoomsToType)
    #expect(preferences.controlShortcut == Self.savedShortcut)
    #expect(preferences.looks == Self.savedLooks)
    #expect(preferences.lastOpened == Self.savedOpened)
  }

  @Test("a Mac with no choices kept starts with Save Energy on, Zoom to Type off and ⌘Esc, and reading writes nothing")
  func firstChoices() throws {
    let suite = try TestDefaults()
    let preferences = Preferences(.live(suite.defaults))
    #expect(preferences.saveEnergy)
    #expect(!preferences.zoomsToType)
    #expect(preferences.controlShortcut == ControlShortcut(keyCode: 53, character: "\u{1b}", modifiers: .command))
    #expect(preferences.looks == MacLooks())
    #expect(preferences.lastOpened.isEmpty)
    #expect(suite.defaults.persistentDomain(forName: suite.name)?.isEmpty ?? true)
  }

  // ⌃⌥C, as `SavedPreferences` keeps it.
  private static let savedShortcut = ControlShortcut(keyCode: 8, character: "c", modifiers: [.control, .option])

  // The names and icons `SavedPreferences` keeps.
  private static var savedLooks: MacLooks {
    var looks = MacLooks()
    looks.thisDevice = MacLook(name: "Desk", icon: .iMac)
    looks.keep(MacLook(name: "Studio", icon: .macStudio), for: "key c3R1ZGlv")
    return looks
  }

  // When each Mac was last opened, as `SavedPreferences` keeps it.
  private static let savedOpened = SavedPreferences.lastOpened.mapValues(Date.init(timeIntervalSinceReferenceDate:))
}
