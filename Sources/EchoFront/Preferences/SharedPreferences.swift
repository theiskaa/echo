import EchoLink
import EchoModel
import EchoWire
import Foundation
import Observation

/// The choices the Mac and iOS keep alike, under the same keys and in the same form, so a choice reads back across
/// launches and updates: when each Mac was last opened and the version of Echo's wire it spoke then, the names and
/// icons chosen for the Macs, Save Energy, Zoom to Type, the control shortcut, Start in Control, the zoom each Mac's
/// displays were left at, the display each Mac always opens on, where files sent to a Mac go there, the actions run
/// lately from the command palette, the apps opened lately on each Mac, and where the person is in the introduction.
/// Each front end gives its own first values.
@MainActor
@Observable
package final class SharedPreferences {
  nonisolated private enum Key {
    static let lastOpened = "lastOpened"
    static let wireVersions = "wireVersions"
    static let macLooks = "macLooks"
    static let saveEnergy = "saveEnergy"
    static let zoomsToType = "zoomsToType"
    static let controlShortcut = "controlShortcut"
    static let startsInControl = "startsInControl"
    static let zooms = "zooms"
    static let keptDisplays = "keptDisplays"
    static let sentFiles = "sentFiles"
    static let paletteRecents = "paletteRecents"
    static let openedApps = "openedApps"
    static let introduction = "introduction"
  }

  @ObservationIgnored private let store: PreferenceStore

  /// When each Mac was last opened from this device, by its paired key or else its address, which its page says.
  package var lastOpened: [String: Date] {
    didSet { store.keep(moments: lastOpened, forKey: Key.lastOpened) }
  }

  /// The version of Echo's wire each Mac spoke when it was last opened from this device, by the same id as
  /// ``lastOpened``: which Macs an update that changes it leaves behind (``UpdateWarning``).
  package var wireVersions: [String: Int] {
    // Versions that can't be written leave the ones last kept; a Mac is named or not by those.
    didSet { store.keep(wireVersions, forKey: Key.wireVersions) }
  }

  /// The names and icons the person chose for this device and the Macs, by each Mac's ``ListedMac/choiceID``.
  package var macLooks: MacLooks {
    // Looks that can't be written leave the ones last kept for the next launch; those chosen show meanwhile.
    didSet { store.keep(macLooks, forKey: Key.macLooks) }
  }

  /// Whether Echo saves energy while Low Power Mode or Low Data Mode is on, as Settings' Save Energy says.
  package var saveEnergy: Bool {
    didSet { store.set(saveEnergy, forKey: Key.saveEnergy) }
  }

  /// Whether typing into text too small to read zooms the picture in about where the person types, as Settings' Zoom
  /// to Type says.
  package var zoomsToType: Bool {
    didSet { store.set(zoomsToType, forKey: Key.zoomsToType) }
  }

  /// The shortcut that takes control and gives it back.
  package var controlShortcut: ControlShortcut {
    // One that can't be written is the first one again at the next launch; the shortcut chosen works meanwhile.
    didSet { store.keepOrClear(controlShortcut, forKey: Key.controlShortcut) }
  }

  /// Whether a Mac opened from this device is controlled from its first picture, where it lets this device control it,
  /// as Settings' Start in Control says: off, so every Mac opens watched, until the person turns it on.
  package var startsInControl: Bool {
    didSet { store.set(startsInControl, forKey: Key.startsInControl) }
  }

  /// The zoom each Mac's displays were last left at, by the Mac's paired key or else its address, then by the display's
  /// number there; a display with none opens at Fit. Forget clears a Mac's.
  package var zooms: [String: [String: KeptZoom]] {
    // Zooms that can't be written leave the ones last kept for the next launch.
    didSet { store.keep(zooms, forKey: Key.zooms) }
  }

  /// The display each Mac always opens on, where the person chose one, by the Mac's paired key or else its address. A
  /// Mac with none, or that no longer has it, opens on its main one. Forget clears a Mac's.
  package var keptDisplays: [String: KeptDisplay] {
    // Displays that can't be written leave the ones last kept for the next launch.
    didSet { store.keep(keptDisplays, forKey: Key.keptDisplays) }
  }

  /// Where files sent from a picker or pasted go on every Mac, as the person chose: saved in the Mac's Downloads, in
  /// Echo, until they choose to place them where they work.
  package var sentFiles: SentFiles {
    didSet { store.set(sentFiles.rawValue, forKey: Key.sentFiles) }
  }

  /// The actions run lately from the command palette on this device, latest first, which it lists first.
  package var paletteRecents: [PaletteAction] {
    didSet { store.set(PaletteRecents.kept(paletteRecents), forKey: Key.paletteRecents) }
  }

  /// The names of the apps opened lately on each Mac from this device, latest first, by the Mac's paired key or else
  /// its address: Actions lists them first. Names alone, never a window's title. Forget clears a Mac's.
  package var openedApps: [String: [String]] {
    // Apps that can't be written leave the ones last kept for the next launch.
    didSet { store.keep(openedApps, forKey: Key.openedApps) }
  }

  /// Where the person is in the introduction. Its word is kept as it changes; while it has none, as before the paired
  /// list is read or when a launch can't know, the word kept before stays.
  package var introduction: IntroductionProgress {
    didSet {
      if let word = introduction.kept, word != oldValue.kept {
        store.set(word, forKey: Key.introduction)
      }
    }
  }

  /// Reads the choices, each as `defaults` says until the person makes it. Reading writes nothing.
  ///
  /// - Parameters:
  ///   - store: Where they are kept.
  ///   - defaults: The front end's first values, and the keys a kept control shortcut can't be.
  package init(_ store: PreferenceStore, defaults: PreferenceDefaults) {
    self.store = store
    let macs = Self.keptMacs(in: store)
    lastOpened = macs.lastOpened
    wireVersions = store.kept(forKey: Key.wireVersions) ?? [:]
    macLooks = macs.looks
    saveEnergy = Self.isOn(Key.saveEnergy, in: store, first: defaults.saveEnergy)
    zoomsToType = Self.isOn(Key.zoomsToType, in: store, first: defaults.zoomsToType)
    startsInControl = store.bool(forKey: Key.startsInControl)
    // Zooms from another version that no longer read are dropped: each display opens at Fit.
    zooms = store.kept(forKey: Key.zooms) ?? [:]
    keptDisplays = store.kept(forKey: Key.keptDisplays) ?? [:]
    // With no choice made, or one this build doesn't know, files are saved: a choice made already is kept.
    sentFiles =
      store.string(forKey: Key.sentFiles)
      .flatMap(SentFiles.init(rawValue:)) ?? .save
    paletteRecents = PaletteRecents.read(store.stringArray(forKey: Key.paletteRecents) ?? [])
    openedApps = store.kept(forKey: Key.openedApps) ?? [:]
    // One that no longer reads, or that is refused now, as one the system or Echo's menus took since, is the first.
    controlShortcut =
      store.kept(ControlShortcut.self, forKey: Key.controlShortcut)
      .flatMap { shortcut in
        let refusal = shortcut.refusal(
          kept: defaults.systemKeeps,
          ownKeys: defaults.ownKeys,
          ownChords: defaults.ownChords
        )
        return refusal == nil ? shortcut : nil
      }
      ?? defaults.controlShortcut
    introduction = IntroductionProgress(
      kept: store.string(forKey: Key.introduction),
      steps: defaults.introductionSteps,
      used: defaults.usedBefore
    )
  }

  /// A Mac was opened now: when, and that it speaks the version of the wire this build does, as it let this one in.
  ///
  /// - Parameters:
  ///   - id: Its ``ListedMac/choiceID``.
  ///   - moment: The time now.
  package func opened(_ id: String, at moment: Date) {
    lastOpened[id] = moment
    wireVersions[id] = Int(WireVersion.current)
  }

  /// A Mac was forgotten: everything kept here under its key, or under its address from before it was paired, goes.
  ///
  /// - Parameter mac: The Mac as it was before the Forget.
  package func forget(_ mac: PairedMac) {
    macLooks.forget(mac.choiceID, at: mac.address)
    for key in ForgetRule.keys(of: mac) {
      lastOpened[key] = nil
      wireVersions[key] = nil
      zooms[key] = nil
      keptDisplays[key] = nil
      openedApps[key] = nil
    }
  }

  /// The zoom a display of the Mac `visit` shows was left at, by its number there; nil for Fit, or with no Mac on show.
  package func keptZoom(_ display: UInt32, in visit: Visit?) -> KeptZoom? {
    visit?.shown.flatMap { zooms[$0.choiceID]?[String(display)] }
  }

  /// Keeps the zoom a display of the Mac `visit` shows was left at, nil for Fit; with no Mac on show, nothing.
  package func keep(_ zoom: KeptZoom?, for display: UInt32, in visit: Visit?) {
    if let mac = visit?.shown?.choiceID {
      zooms[mac, default: [:]][String(display)] = zoom
    }
  }

  /// An app, or a window of one, was opened on a Mac by its name.
  ///
  /// - Parameters:
  ///   - app: The app's name there.
  ///   - mac: The Mac's ``ListedMac/choiceID``.
  package func opened(_ app: String, on mac: String) {
    openedApps[mac] = PaletteRecents.noting(onMac: app, in: openedApps[mac] ?? [])
  }

  /// Reads the lists again, as another copy of Echo may have changed them since this one read them: a change to a list
  /// writes the whole of it, so one made over the older reading would drop what that copy kept. A list that can't be
  /// read now stays as it is here, and isn't written.
  package func readListsAgain() {
    let opened = store.keptMoments(forKey: Key.lastOpened)
    if !opened.isEmpty {
      lastOpened = opened
    }
    if let kept = store.kept([String: Int].self, forKey: Key.wireVersions) {
      wireVersions = kept
    }
    if let kept = store.kept(MacLooks.self, forKey: Key.macLooks) {
      macLooks = kept
    }
    if let kept = store.kept([String: [String: KeptZoom]].self, forKey: Key.zooms) {
      zooms = kept
    }
    if let kept = store.kept([String: KeptDisplay].self, forKey: Key.keptDisplays) {
      keptDisplays = kept
    }
    if let kept = store.stringArray(forKey: Key.paletteRecents) {
      paletteRecents = PaletteRecents.read(kept)
    }
    if let kept = store.kept([String: [String]].self, forKey: Key.openedApps) {
      openedApps = kept
    }
  }

  /// The names and icons chosen for the Macs and when each was last opened, as kept now, for a reader with no window:
  /// nothing is written. Looks from another version that no longer read are dropped: each Mac shows its own name and
  /// icon again.
  ///
  /// - Parameter store: Where they are kept.
  /// - Returns: The looks, and when each Mac was last opened, by its paired key or else its address.
  nonisolated package static func keptMacs(in store: PreferenceStore) -> (
    looks: MacLooks, lastOpened: [String: Date]
  ) {
    (store.kept(forKey: Key.macLooks) ?? MacLooks(), store.keptMoments(forKey: Key.lastOpened))
  }

  // The switch kept, or else registered, under a key; `first` when there is neither.
  private static func isOn(_ key: String, in store: PreferenceStore, first: Bool) -> Bool {
    store.object(forKey: key) == nil ? first : store.bool(forKey: key)
  }
}
