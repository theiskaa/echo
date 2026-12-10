import EchoUI

/// The keys row as it shows: every key it has, each with its face, what VoiceOver reads for it and, for a modifier,
/// its latch; which page shows, which More reads out; and whether its keys send. Esc and Tab show as a Mac prints
/// them, the modifiers and ⌦ as their glyphs, the arrows and Switch Apps and Spotlight as symbols. Its keys are those
/// a touch screen lacks: no key for how fingers point, as touch has no gestures yet, and none for the soft keyboard,
/// which nothing brings up yet. Pure.
nonisolated enum KeyRowPresenter {
  // The keys of the first page, before More's own.
  private static let firstKeys: [KeyRowKey] = [
    .escape, .tab, .control, .option, .command, .shift, .left, .right, .up, .down, .arrows, .paste, .more,
  ]

  /// The row's state.
  ///
  /// - Parameters:
  ///   - latches: The modifiers' latches.
  ///   - page: Which page shows: 0 for the first.
  ///   - pages: How many pages the row has at its width.
  ///   - isEnabled: Whether its keys send: not while the picture is paused.
  /// - Returns: What the row draws.
  static func state(latches: [KeyRowKey: Latch], page: Int, pages: Int, isEnabled: Bool) -> KeyRowState {
    let caps = (firstKeys + KeyRowFit.moreKeys)
      .map { cap($0, latches: latches, page: page, pages: pages) }
    return KeyRowState(caps: caps, page: page, isEnabled: isEnabled)
  }

  // One key as it shows.
  private static func cap(_ key: KeyRowKey, latches: [KeyRowKey: Latch], page: Int, pages: Int) -> KeyRowCap {
    switch key {
    case .control, .option, .command, .shift:
      let latch = latches[key] ?? .off
      return KeyRowCap(key: key, face: .glyph(glyph(key)), name: name(key), value: value(latch), latch: latch)
    case .arrows:
      let parts = [KeyRowKey.up, .down, .left, .right]
        .map { cap($0, latches: latches, page: page, pages: pages) }
      return KeyRowCap(key: key, face: .arrows, name: KeyRowWords.arrows, parts: parts)
    case .more:
      let value = KeyRowWords.page(page + 1, of: max(pages, 1))
      return KeyRowCap(key: key, face: .symbol("ellipsis"), name: KeyRowWords.more, value: value)
    case .paste:
      return KeyRowCap(key: key, face: .paste, name: KeyRowWords.paste)
    default:
      return KeyRowCap(key: key, face: face(key), name: name(key))
    }
  }

  private static func glyph(_ key: KeyRowKey) -> String {
    switch key {
    case .control: "⌃"
    case .option: "⌥"
    case .command: "⌘"
    default: "⇧"
    }
  }

  // The face of a key that neither latches nor is drawn by the system.
  private static func face(_ key: KeyRowKey) -> KeyRowFace {
    switch key {
    case .escape: .word(KeyRowWords.escFace)
    case .tab: .word(KeyRowWords.tabFace)
    case .left: .symbol("arrow.left")
    case .right: .symbol("arrow.right")
    case .up: .symbol("arrow.up")
    case .down: .symbol("arrow.down")
    case .function(let number): .word(KeyRowWords.function(number))
    case .forwardDelete: .glyph("⌦")
    case .home: .word(KeyRowWords.homeFace)
    case .end: .word(KeyRowWords.endFace)
    case .pageUp: .word(KeyRowWords.pageUpFace)
    case .pageDown: .word(KeyRowWords.pageDownFace)
    case .switchApps: .symbol("square.on.square")
    case .spotlight: .symbol("magnifyingglass")
    default: .word("")
    }
  }

  private static func name(_ key: KeyRowKey) -> String {
    switch key {
    case .escape: KeyRowWords.escape
    case .tab: KeyRowWords.tab
    case .control: KeyRowWords.control
    case .option: KeyRowWords.option
    case .command: KeyRowWords.command
    case .shift: KeyRowWords.shift
    case .left: KeyRowWords.left
    case .right: KeyRowWords.right
    case .up: KeyRowWords.up
    case .down: KeyRowWords.down
    case .function(let number): KeyRowWords.function(number)
    case .forwardDelete: KeyRowWords.forwardDelete
    case .home: KeyRowWords.home
    case .end: KeyRowWords.end
    case .pageUp: KeyRowWords.pageUp
    case .pageDown: KeyRowWords.pageDown
    case .switchApps: KeyRowWords.switchApps
    case .spotlight: KeyRowWords.spotlight
    default: ""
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
