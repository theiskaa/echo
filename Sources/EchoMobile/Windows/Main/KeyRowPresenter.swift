import EchoUI

/// The keys row as it shows: the person's keys where they placed them, More and the arrows in the right card, and
/// More's tray with Customize last, each with its face, what VoiceOver reads for it and, for a modifier, its latch;
/// whether the tray is open, which More reads out and shows filled; whether its keys play haptics; the tip over it,
/// while one shows; where the middle rests and whether it slides once to show it scrolls; and whether its keys send.
/// More always stands, its tray ending in Customize. Esc, Tab and More show as words, as a Mac prints its keys' names,
/// the modifiers and ⌦ as their glyphs, the arrows, Paste, the mode, Switch Apps, Spotlight and the Mac's system
/// actions as symbols. The mode key shows how fingers point now, Touch or Trackpad, and the system actions' keys say
/// the gesture that does the same. A shortcut of the person's shows its keys as macOS writes them and reads its name,
/// with its keys' names as its value. No key for the on-screen keyboard until typing with it is built, which comes
/// next. Pure.
nonisolated enum KeyRowPresenter {
  /// The row's state.
  ///
  /// - Parameters:
  ///   - shown: The modifiers' latches, whether the tray is open, and the arrow going.
  ///   - choice: Where the person's keys stand, and their own shortcuts.
  ///   - isEnabled: Whether its keys send.
  ///   - haptics: Whether its keys play haptics.
  ///   - tip: The tip over it, if one shows.
  ///   - mode: How fingers point now, which the mode key shows.
  ///   - middleStart: The key first in view where the middle rests.
  ///   - nudges: Whether the middle slides once and back as it first scrolls.
  /// - Returns: What the row draws.
  static func state(
    _ shown: KeyRowPresses.Shown,
    choice: KeyRowChoice = KeyRowChoice(),
    isEnabled: Bool,
    haptics: Bool = false,
    tip: KeyRowTip? = nil,
    mode: TouchMode = .touch,
    middleStart: KeyRowKey? = nil,
    nudges: Bool = false
  ) -> KeyRowState {
    let row = choice.row
    let right: [KeyRowKey] = [.more] + (row.arrows ? [.arrows] : [])
    let tray = row.more + [.customize]
    let arrows: [KeyRowKey] = row.arrows ? [.left, .up, .down, .right] : []
    return KeyRowState(
      caps: (row.left + row.middle + right + arrows + tray)
        .map { cap($0, shown, mode: mode, shortcuts: choice.shortcuts) },
      left: row.left,
      middle: row.middle,
      right: right,
      tray: tray,
      trayOpen: shown.trayOpen,
      haptics: haptics,
      tip: tip,
      isEnabled: isEnabled,
      middleStart: middleStart,
      nudges: nudges
    )
  }

  /// A key as it shows at rest, nothing latched, as Customize Keys lists it.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - shortcuts: The person's own shortcuts, one of which it may be.
  /// - Returns: Its face and name.
  static func cap(_ key: KeyRowKey, shortcuts: [RowShortcut]) -> KeyRowCap {
    cap(key, KeyRowPresses.Shown(), mode: .touch, shortcuts: shortcuts)
  }

  /// A shortcut's keys as VoiceOver reads them, each by its name: "Option Shift Command Delete".
  ///
  /// - Returns: Their names.
  static func spoken(_ shortcut: RowShortcut) -> String {
    (RowShortcutRules.modifiers.filter { shortcut.modifiers.contains($0.modifier) }
      .map(\.key) + [shortcut.key])
      .map { look($0).1 }
      .joined(separator: " ")
  }

  /// The tip about pasting without being asked.
  static let pasteTip = KeyRowTip(words: KeyRowWords.pasteTip, open: KeyRowWords.openSettings)
  /// The tip that says the middle's keys scroll, where Reduce Motion stops their slide.
  static let scrollTip = KeyRowTip(words: KeyRowWords.scrollTip, open: nil)

  // One key as it shows: a modifier with its latch, More with its tray, the pad with its four arrows, the mode key with
  // the mode, and a system action's key with its gesture.
  private static func cap(
    _ key: KeyRowKey,
    _ shown: KeyRowPresses.Shown,
    mode: TouchMode,
    shortcuts: [RowShortcut]
  ) -> KeyRowCap {
    if case .shortcut(let id) = key {
      let shortcut = shortcuts.first { $0.id == id }
      return KeyRowCap(
        key: key,
        face: .word(shortcut.map(RowShortcutRules.keys) ?? ""),
        name: shortcut.map(RowShortcutRules.name) ?? "",
        value: shortcut.map(spoken)
      )
    }
    let (face, name) = look(key)
    var cap = KeyRowCap(key: key, face: face, name: name, hint: KeyRowWords.hint(key))
    if key == .mode {
      cap.face = .symbol(mode == .touch ? KeyRowSymbols.mode : KeyRowSymbols.trackpadMode)
      cap.value = mode == .touch ? KeyRowWords.touch : KeyRowWords.trackpad
    }
    if key.isModifier {
      let latch = shown.latches[key] ?? .off
      cap.latch = latch
      cap.value = value(latch)
    }
    if key == .more {
      cap.value = shown.trayOpen ? KeyRowWords.trayShown : KeyRowWords.trayHidden
      cap.isOn = shown.trayOpen
    }
    if key == .arrows {
      cap.parts = [KeyRowKey.up, .down, .left, .right]
        .map { Self.cap($0, shown, mode: mode, shortcuts: shortcuts) }
    }
    return cap
  }

  // What a key shows on its face, and what VoiceOver calls it.
  private static func look(_ key: KeyRowKey) -> (KeyRowFace, String) {
    switch key {
    case .escape: (.word(KeyRowWords.escFace), KeyRowWords.escape)
    case .tab: (.word(KeyRowWords.tabFace), KeyRowWords.tab)
    case .space: (.word(KeyRowWords.spaceFace), KeyRowWords.space)
    case .returnKey: (.word(KeyRowWords.returnFace), KeyRowWords.returnKey)
    case .delete: (.glyph(KeyRowSymbols.delete), KeyRowWords.delete)
    case .control: (.glyph(KeyRowSymbols.control), KeyRowWords.control)
    case .option: (.glyph(KeyRowSymbols.option), KeyRowWords.option)
    case .command: (.glyph(KeyRowSymbols.command), KeyRowWords.command)
    case .shift: (.glyph(KeyRowSymbols.shift), KeyRowWords.shift)
    case .left: (.symbol(KeyRowSymbols.left), KeyRowWords.left)
    case .right: (.symbol(KeyRowSymbols.right), KeyRowWords.right)
    case .up: (.symbol(KeyRowSymbols.up), KeyRowWords.up)
    case .down: (.symbol(KeyRowSymbols.down), KeyRowWords.down)
    case .arrows: (.arrows, KeyRowWords.arrows)
    case .mode: (.symbol(KeyRowSymbols.mode), KeyRowWords.pointing)
    case .paste: (.symbol(KeyRowSymbols.paste), KeyRowWords.paste)
    case .more: (.word(KeyRowWords.moreFace), KeyRowWords.more)
    case .keyboard: (.symbol(KeyRowSymbols.keyboard), KeyRowWords.showKeyboard)
    case .function(let number): (.word(KeyRowWords.function(number)), KeyRowWords.function(number))
    case .forwardDelete: (.glyph(KeyRowSymbols.forwardDelete), KeyRowWords.forwardDelete)
    case .home: (.word(KeyRowWords.homeFace), KeyRowWords.home)
    case .end: (.word(KeyRowWords.endFace), KeyRowWords.end)
    case .pageUp: (.word(KeyRowWords.pageUpFace), KeyRowWords.pageUp)
    case .pageDown: (.word(KeyRowWords.pageDownFace), KeyRowWords.pageDown)
    case .switchApps: (.symbol(KeyRowSymbols.switchApps), KeyRowWords.switchApps)
    case .spotlight: (.symbol(KeyRowSymbols.spotlight), KeyRowWords.spotlight)
    case .missionControl: (.symbol(KeyRowSymbols.missionControl), KeyRowWords.missionControl)
    case .appWindows: (.symbol(KeyRowSymbols.appWindows), KeyRowWords.appWindows)
    case .showDesktop: (.symbol(KeyRowSymbols.showDesktop), KeyRowWords.showDesktop)
    case .apps: (.symbol(KeyRowSymbols.apps), KeyRowWords.apps)
    case .notificationCenter: (.symbol(KeyRowSymbols.notificationCenter), KeyRowWords.notificationCenter)
    case .desktopLeft: (.symbol(KeyRowSymbols.desktopLeft), KeyRowWords.desktopLeft)
    case .desktopRight: (.symbol(KeyRowSymbols.desktopRight), KeyRowWords.desktopRight)
    case .lookUp: (.symbol(KeyRowSymbols.lookUp), KeyRowWords.lookUp)
    case .customize: (.symbol(KeyRowSymbols.customize), KeyRowWords.customize)
    case .shortcut: (.word(""), "")
    }
  }

  // What VoiceOver reads after a modifier's name.
  private static func value(_ latch: Latch) -> String {
    switch latch {
    case .off: KeyRowWords.off
    case .once: KeyRowWords.once
    case .locked: KeyRowWords.locked
    case .held: KeyRowWords.held
    }
  }
}
