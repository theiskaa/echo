import EchoFront
import EchoTestSupport
import EchoUI
import Foundation
import Testing

@testable import EchoMobile

extension MobilePreferencesTests {
  @Test("the choices both front ends keep, as an earlier build saved them, read back on iOS")
  func savedChoicesReadBack() throws {
    let suite = try TestDefaults()
    SavedPreferences.write(into: suite.defaults, saveEnergy: false, zoomsToType: false)
    let preferences = MobilePreferences(.live(suite.defaults), kind: .iPad)
    #expect(!preferences.saveEnergy)
    #expect(!preferences.zoomsToType)
    #expect(preferences.controlShortcut == Self.savedShortcut)
    #expect(preferences.macLooks == Self.savedLooks)
    #expect(preferences.lastOpened == Self.savedOpened)
    let kept = SharedPreferences.keptMacs(in: .live(suite.defaults))
    #expect(kept.looks == Self.savedLooks)
    #expect(kept.lastOpened == Self.savedOpened)
  }

  @Test("the choices both front ends keep are written on iOS under the keys and in the form an earlier build used")
  func savedChoicesWritten() throws {
    let suite = try TestDefaults()
    let preferences = MobilePreferences(.live(suite.defaults), kind: .iPhone)
    preferences.saveEnergy = false
    preferences.zoomsToType = false
    preferences.controlShortcut = Self.savedShortcut
    preferences.macLooks = Self.savedLooks
    preferences.lastOpened = Self.savedOpened
    #expect(SavedPreferences.differences(in: suite, saveEnergy: false, zoomsToType: false) == [])
  }

  @Test("a device with no choices kept starts with Save Energy and Zoom to Type on and ⌘/, and reading writes nothing")
  func firstChoices() throws {
    let suite = try TestDefaults()
    let preferences = MobilePreferences(.live(suite.defaults), kind: .iPhone)
    #expect(preferences.saveEnergy)
    #expect(preferences.zoomsToType)
    #expect(preferences.controlShortcut == ControlShortcut(keyCode: 44, character: "/", modifiers: .command))
    #expect(preferences.macLooks == MacLooks())
    #expect(preferences.lastOpened.isEmpty)
    #expect(suite.defaults.persistentDomain(forName: suite.name)?.isEmpty ?? true)
  }

  @Test("the actions run lately from the palette are kept on the device and read back at the next launch")
  func paletteRecents() throws {
    let suite = try TestDefaults()
    let preferences = MobilePreferences(.live(suite.defaults), kind: .iPhone)
    #expect(preferences.paletteRecents.isEmpty)
    preferences.paletteRecents = [.toggleStats, .settings]
    #expect(MobilePreferences(.live(suite.defaults), kind: .iPhone).paletteRecents == [.toggleStats, .settings])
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
