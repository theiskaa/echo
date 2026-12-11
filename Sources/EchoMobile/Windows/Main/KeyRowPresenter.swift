import EchoUI

/// The keys row as it shows: the keys it can hold and those More's tray holds, each with its face, what VoiceOver reads
/// for it and, for a modifier, its latch; whether the tray is open, which More reads out and shows filled; the arrow
/// going, with how many have gone; whether its keys play haptics; the tip about pasting, while it shows; and whether
/// its keys send. Esc, Tab and More show as words, as a Mac prints its keys' names, the modifiers and ⌦ as their
/// glyphs, the arrows, Paste, the mode, Switch Apps, Spotlight and the Mac's system actions as symbols. The mode key
/// shows how fingers point now, Touch or Trackpad, and the system actions' keys say the gesture that does the same. No
/// key for the on-screen keyboard until typing with it is built, which comes next. Pure.
nonisolated enum KeyRowPresenter {
  // The keys the row can hold.
  private static let first: [KeyRowKey] = [
    .escape, .tab, .control, .option, .command, .shift, .left, .right, .up, .down, .arrows, .paste, .mode, .more,
  ]
  // The keys More's tray holds after the row's that didn't fit: F1 to F12, ⌦, Home, End, Page Up and Page Down, Switch
  // Apps and Spotlight, then the Mac's system actions, for the gestures glass can't make and anyone who can't swipe.
  private static let more: [KeyRowKey] =
    functionKeys + [.forwardDelete, .home, .end, .pageUp, .pageDown, .switchApps, .spotlight] + systemKeys
  private static let systemKeys: [KeyRowKey] = [.missionControl, .appWindows, .showDesktop, .apps, .notificationCenter]
  private static let functionKeys = (1...12)
    .map(KeyRowKey.function)

  /// The row's state.
  ///
  /// - Parameters:
  ///   - shown: The modifiers' latches, whether the tray is open, and the arrow going.
  ///   - isEnabled: Whether its keys send.
  ///   - haptics: Whether its keys play haptics.
  ///   - tip: Whether the tip about pasting without being asked shows over it.
  ///   - mode: How fingers point now, which the mode key shows.
  /// - Returns: What the row draws.
  static func state(
    _ shown: KeyRowPresses.Shown,
    isEnabled: Bool,
    haptics: Bool = false,
    tip: Bool = false,
    mode: TouchMode = .touch
  ) -> KeyRowState {
    KeyRowState(
      caps: first.map { cap($0, shown, mode: mode) },
      more: more.map { cap($0, shown, mode: mode) },
      trayOpen: shown.trayOpen,
      haptics: haptics,
      tip: tip ? KeyRowTip(words: KeyRowWords.pasteTip, open: KeyRowWords.openSettings) : nil,
      isEnabled: isEnabled
    )
  }

  // One key as it shows: a modifier with its latch, More with its tray, the pad with its four arrows, the mode key with
  // the mode, and a system action's key with its gesture.
  private static func cap(_ key: KeyRowKey, _ shown: KeyRowPresses.Shown, mode: TouchMode) -> KeyRowCap {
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
        .map { Self.cap($0, shown, mode: mode) }
    }
    return cap
  }

  // What a key shows on its face, and what VoiceOver calls it.
  private static func look(_ key: KeyRowKey) -> (KeyRowFace, String) {
    switch key {
    case .escape: (.word(KeyRowWords.escFace), KeyRowWords.escape)
    case .tab: (.word(KeyRowWords.tabFace), KeyRowWords.tab)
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
