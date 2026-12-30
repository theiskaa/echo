import CoreGraphics
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoFront

@MainActor
struct SharedPreferencesTests {
  // First values unlike either front end's, so a value read can only have come from them.
  private static let firsts = PreferenceDefaults(
    saveEnergy: false,
    zoomsToType: true,
    controlShortcut: ControlShortcut(keyCode: KeyCode.grave, character: "`", modifiers: [.control, .command]),
    systemKeeps: [KeyChord(keyCode: KeyCode.c, modifiers: [.control, .option])],
    ownKeys: [MenuChord("d", [.control, .option])],
    introductionSteps: IntroductionProgress.mac
  )

  @Test("each choice reads as the first values given until the person makes it, and reading writes nothing")
  func firstValues() throws {
    let suite = try TestDefaults()
    let preferences = SharedPreferences(.live(suite.defaults), defaults: Self.firsts)
    #expect(!preferences.saveEnergy)
    #expect(preferences.zoomsToType)
    #expect(preferences.controlShortcut == Self.firsts.controlShortcut)
    #expect(preferences.macLooks == MacLooks())
    #expect(preferences.lastOpened.isEmpty)
    #expect(preferences.sentFiles == .save)
    #expect(!preferences.startsInControl)
    #expect(suite.defaults.persistentDomain(forName: suite.name)?.isEmpty ?? true)
  }

  @Test("where the person is in the introduction is kept as it changes, and a launch that can't know keeps the word")
  func keptIntroduction() throws {
    let suite = try TestDefaults()
    let store = PreferenceStore.live(suite.defaults)
    let first = SharedPreferences(store, defaults: Self.firsts)
    #expect(first.introduction.standing == .reading)
    first.introduction.resolve(paired: false)
    first.introduction.next()
    #expect(suite.defaults.string(forKey: "introduction") == "use")
    let again = SharedPreferences(store, defaults: Self.firsts)
    #expect(again.introduction.step == .use)
    again.introduction.setAside()
    #expect(suite.defaults.string(forKey: "introduction") == "use")
  }

  @Test("choices made are read back over the first values")
  func madeChoices() throws {
    let suite = try TestDefaults()
    let first = SharedPreferences(.live(suite.defaults), defaults: Self.firsts)
    let chosen = ControlShortcut(keyCode: KeyCode.b, character: "b", modifiers: [.control, .option])
    first.saveEnergy = true
    first.zoomsToType = false
    first.controlShortcut = chosen
    first.startsInControl = true
    let again = SharedPreferences(.live(suite.defaults), defaults: Self.firsts)
    #expect(again.saveEnergy)
    #expect(!again.zoomsToType)
    #expect(again.controlShortcut == chosen)
    #expect(again.startsInControl)
  }

  @Test("where sent files go reads back as chosen, Place kept over the first Save, and a choice not known saves them")
  func keptSentFiles() throws {
    let suite = try TestDefaults()
    let store = PreferenceStore.live(suite.defaults)
    SharedPreferences(store, defaults: Self.firsts).sentFiles = .place
    #expect(SharedPreferences(store, defaults: Self.firsts).sentFiles == .place)
    suite.defaults.set("elsewhere", forKey: "sentFiles")
    #expect(SharedPreferences(store, defaults: Self.firsts).sentFiles == .save)
  }

  @Test("the zoom each Mac's displays were left at reads back under the key iOS kept it by, and one unread is none")
  func keptZooms() throws {
    let suite = try TestDefaults()
    let store = PreferenceStore.live(suite.defaults)
    #expect(SharedPreferences(store, defaults: Self.firsts).zooms.isEmpty)
    let first = SharedPreferences(store, defaults: Self.firsts)
    let kept = KeptZoom(zoom: 1.5, middle: CGPoint(x: 0.25, y: 0.75))
    first.zooms["studio"] = ["2": kept]
    #expect(SharedPreferences(store, defaults: Self.firsts).zooms == ["studio": ["2": kept]])
    #expect(suite.defaults.data(forKey: "zooms") != nil)
    suite.defaults.set(Data("no".utf8), forKey: "zooms")
    #expect(SharedPreferences(store, defaults: Self.firsts).zooms.isEmpty)
  }

  @Test("a forgotten Mac's key and address are in no list kept here, nor in what is saved, and another Mac's stay")
  func forgotten() throws {
    let suite = try TestDefaults()
    let store = PreferenceStore.live(suite.defaults)
    let work = PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: true)
    let preferences = SharedPreferences(store, defaults: Self.firsts)
    let display = KeptDisplay(.builtIn)
    for id in [work.choiceID, "work.local", "mini.local"] {
      preferences.opened(id, at: Date(timeIntervalSince1970: 1))
      preferences.macLooks.keep(MacLook(name: "Desk"), for: id)
      preferences.zooms[id] = ["1": KeptZoom(zoom: 2, middle: .zero)]
      preferences.keptDisplays[id] = display
      preferences.opened("Notes", on: id)
    }
    preferences.forget(work)
    let again = SharedPreferences(store, defaults: Self.firsts)
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk"), for: "mini.local")
    for kept in [preferences, again] {
      #expect(Array(kept.lastOpened.keys) == ["mini.local"])
      #expect(Array(kept.wireVersions.keys) == ["mini.local"])
      #expect(Array(kept.zooms.keys) == ["mini.local"])
      #expect(kept.keptDisplays == ["mini.local": display])
      #expect(kept.openedApps == ["mini.local": ["Notes"]])
      #expect(kept.macLooks == looks)
    }
  }

  @Test("a display's zoom is kept by the Mac on show and the display's number there, and nowhere with no Mac on show")
  func keptZoomOfVisit() async throws {
    let suite = try TestDefaults()
    let front = try await RecordedFront.home(dial: RecordedFront.unanswered)
    let visit = Visit(front: front.front, clock: ManualClock())
    let preferences = SharedPreferences(.live(suite.defaults), defaults: Self.firsts)
    let kept = KeptZoom(zoom: 1.5, middle: CGPoint(x: 0.25, y: 0.75))
    preferences.keep(kept, for: 2, in: visit)
    #expect(preferences.zooms.isEmpty)
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    preferences.keep(kept, for: 2, in: visit)
    #expect(preferences.zooms == ["Studio.local": ["2": kept]])
    #expect(preferences.keptZoom(2, in: visit) == kept)
    #expect(preferences.keptZoom(1, in: visit) == nil)
    preferences.keep(nil, for: 2, in: visit)
    #expect(preferences.keptZoom(2, in: visit) == nil)
    visit.disconnect()
  }

  @Test("zooms an iPad kept before the Mac kept them too read back as they were written")
  func keptZoomsFromBefore() throws {
    let suite = try TestDefaults()
    let written = #"{"studio":{"2":{"zoom":1.5,"x":0.25,"y":0.75}},"desk":{"1":{"zoom":2,"x":0.5,"y":0.5}}}"#
    suite.defaults.set(Data(written.utf8), forKey: "zooms")
    let zooms = SharedPreferences(.live(suite.defaults), defaults: Self.firsts).zooms
    #expect(zooms["studio"]?["2"] == KeptZoom(zoom: 1.5, middle: CGPoint(x: 0.25, y: 0.75)))
    #expect(zooms["desk"]?["1"] == KeptZoom(zoom: 2, middle: CGPoint(x: 0.5, y: 0.5)))
  }

  @Test("a control shortcut kept that the system keeps, or one of Echo's menus answers, reads as the first one")
  func refusedShortcut() throws {
    let suite = try TestDefaults()
    let store = PreferenceStore.live(suite.defaults)
    let first = SharedPreferences(store, defaults: Self.firsts)
    first.controlShortcut = ControlShortcut(keyCode: KeyCode.c, character: "c", modifiers: [.control, .option])
    #expect(SharedPreferences(store, defaults: Self.firsts).controlShortcut == Self.firsts.controlShortcut)
    first.controlShortcut = ControlShortcut(keyCode: KeyCode.d, character: "d", modifiers: [.control, .option])
    #expect(SharedPreferences(store, defaults: Self.firsts).controlShortcut == Self.firsts.controlShortcut)
  }

  @Test("what is kept for the Macs reads the same with no window as the window keeps it, and nothing until then")
  func keptMacs() throws {
    let suite = try TestDefaults()
    let store = PreferenceStore.live(suite.defaults)
    #expect(SharedPreferences.keptMacs(in: store).looks == MacLooks())
    #expect(SharedPreferences.keptMacs(in: store).lastOpened.isEmpty)
    let preferences = SharedPreferences(store, defaults: Self.firsts)
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk", icon: .iMac), for: "key c3R1ZGlv")
    preferences.macLooks = looks
    let opened = Date(timeIntervalSinceReferenceDate: 786_000_000)
    preferences.lastOpened["key c3R1ZGlv"] = opened
    let kept = SharedPreferences.keptMacs(in: store)
    #expect(kept.looks == looks)
    #expect(kept.lastOpened == ["key c3R1ZGlv": opened])
  }

  @Test("a name kept by another copy of Echo outlasts this copy's next change")
  func namesFromAnotherCopy() throws {
    let suite = try TestDefaults()
    let store = PreferenceStore.live(suite.defaults)
    let copy = SharedPreferences(store, defaults: Self.firsts)
    let another = SharedPreferences(store, defaults: Self.firsts)
    another.macLooks.keep(MacLook(name: "Desk"), for: "desk")
    copy.readListsAgain()
    copy.macLooks.keep(MacLook(name: "Shelf"), for: "shelf")
    let kept = SharedPreferences.keptMacs(in: store).looks
    #expect(kept.look("desk").name == "Desk")
    #expect(kept.look("shelf").name == "Shelf")
  }

  @Test("each list read again is as another copy of Echo kept it, or stays as it is here when none can be read")
  func listsReadAgain() throws {
    let suite = try TestDefaults()
    let store = PreferenceStore.live(suite.defaults)
    let copy = SharedPreferences(store, defaults: Self.firsts)
    let another = SharedPreferences(store, defaults: Self.firsts)
    another.opened("desk", at: Date(timeIntervalSinceReferenceDate: 786_000_000))
    another.zooms["desk"] = ["1": KeptZoom(zoom: 2, middle: CGPoint(x: 0.5, y: 0.5))]
    another.keptDisplays["desk"] = KeptDisplay(.builtIn)
    another.macLooks.keep(MacLook(name: "Desk"), for: "desk")
    another.opened("Notes", on: "desk")
    func isTaken() -> Bool {
      copy.lastOpened == another.lastOpened && copy.wireVersions == another.wireVersions
        && copy.zooms == another.zooms && copy.keptDisplays == another.keptDisplays && copy.macLooks == another.macLooks
        && copy.openedApps == another.openedApps
    }
    #expect(!isTaken())
    copy.readListsAgain()
    #expect(isTaken())
    suite.defaults.removePersistentDomain(forName: suite.name)
    copy.readListsAgain()
    #expect(isTaken())
    #expect(suite.defaults.persistentDomain(forName: suite.name)?.isEmpty ?? true)
  }

  @Test("a Mac opened is kept with the wire version it spoke, and read back at the next launch")
  func openedKeepsWire() throws {
    let suite = try TestDefaults()
    let store = PreferenceStore.live(suite.defaults)
    let opened = Date(timeIntervalSinceReferenceDate: 786_000_000)
    SharedPreferences(store, defaults: Self.firsts)
      .opened("key c3R1ZGlv", at: opened)
    let again = SharedPreferences(store, defaults: Self.firsts)
    #expect(again.lastOpened == ["key c3R1ZGlv": opened])
    #expect(again.wireVersions == ["key c3R1ZGlv": Int(WireVersion.current)])
  }
}
