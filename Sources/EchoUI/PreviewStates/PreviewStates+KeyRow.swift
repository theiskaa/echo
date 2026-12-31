#if DEBUG
  import SwiftUI

  extension PreviewStates {
    static func phoneLayout(_ row: KeyRowState) -> KeyRowFit.Layout {
      KeyRowFit.layout(
        width: phoneWidth,
        key: KeyRowLayout.key,
        left: row.left,
        middle: row.middle,
        right: row.right,
        shortcuts: row.shortcuts
      )
    }

    /// The glass of a card of a phone's row, which holds no talk.
    @MainActor static var phoneGlass: TalkCard<TalkPiece> {
      TalkCard(talk: nil, place: nil, radius: KeyRowFit.height(key: KeyRowLayout.key) / 2) { talk in
        TalkPiece(card: .middle, talk: talk, key: KeyRowLayout.key) { _ in }
      }
    }

    /// A room for the row's cards with a fold 40 points wide down its middle: its width, the span the fold takes of it,
    /// and how many keys the middle card holds.
    static let rowFoldRoom: CGFloat = 800
    static let rowFold: ClosedRange<CGFloat>? = 380...420
    static let rowFoldKeys = 8

    /// The keys row as iOS shows it while the person controls the Mac: nothing latched, the person's keys in the
    /// middle.
    static var keyRow: KeyRowState {
      keyRow(latches: [:], swapped: false)
    }

    /// ⌘ held for the next key and ⇧ locked.
    static var keyRowLatched: KeyRowState {
      keyRow(latches: [.command: .once, .shift: .locked], swapped: false)
    }

    /// More on: the shortcut keys in the middle in place of the person's, ⇧ locked out of sight there, which More's
    /// dot tells.
    static var keyRowSwapped: KeyRowState {
      keyRow(latches: [.shift: .locked], swapped: true)
    }

    /// The shortcut keys swapped in and the list of every key open from All Keys at their end.
    static var keyRowAllKeys: KeyRowState {
      variant(keyRowSwapped) { $0.allKeys = allKeys }
    }

    /// ⌃ held for the next key, which a phone's middle scrolls out of view: it pins to the middle's edge.
    static var keyRowPinned: KeyRowState {
      variant(keyRow(latches: [.control: .once], swapped: false)) { $0.middleStart = .option }
    }

    /// The person's own arrangement, with a shortcut of theirs in the middle and the arrows hidden.
    static var keyRowArranged: KeyRowState {
      var row = keyRow
      let shortcut = KeyRowKey.shortcut("preview")
      row.caps.append(KeyRowCap(key: shortcut, face: .word("⌘⇧4"), name: "Screenshot", value: "⌘⇧4"))
      row.left = [.palette, .talk, .escape]
      row.middle = [.command, .shift, shortcut, .tab, .paste]
      row.right = [.more, .keyboard]
      return row
    }

    /// The person's own arrangement with the two keys for the Mac's windows on it, Windows pinned beside Actions.
    static var keyRowWindowKeys: KeyRowState {
      variant(keyRow) {
        $0.left.append(.windows)
        $0.middle.insert(.lastWindow, at: 2)
      }
    }

    /// The person's longest shortcut, four modifiers and F12, among the usual keys: its modifiers stand over its key.
    static var keyRowLongShortcut: KeyRowState {
      var row = keyRow
      let shortcut = KeyRowKey.shortcut("preview")
      let face = KeyRowFace.shortcut(modifiers: "⌃⌥⇧⌘", key: "F12")
      row.caps.append(KeyRowCap(key: shortcut, face: face, name: "Long", value: "⌃⌥⇧⌘F12"))
      row.middle.insert(shortcut, at: 1)
      return row
    }

    /// With a hardware keyboard attached: no on-screen keyboard, so no Keyboard key, and the arrows alone in a circle.
    /// The rows the rails' previews draw: the person's keys, the shortcut keys, and with a hardware keyboard.
    static var railRows: [KeyRowState] {
      [keyRow, keyRowSwapped, keyRowHardware]
    }

    static var keyRowHardware: KeyRowState {
      variant(keyRow) { $0.right = [.more, .arrows] }
    }

    /// The row with Echo's keyboard up: the Keyboard key beside the arrows puts it away.
    static func keyRowTyping(_ row: KeyRowState) -> KeyRowState {
      var row = row
      if let keyboard = row.caps.firstIndex(where: { $0.key == .keyboard }) {
        row.caps[keyboard].face = .symbol(KeyRowSymbols.hideKeyboard)
        row.caps[keyboard].name = "Hide Keyboard"
      }
      return row
    }

    /// The tip the first time the row's Paste is used.
    static var keyRowPasteTip: KeyRowState {
      variant(keyRow) { $0.tip = pasteTip }
    }

    /// The tip when the row's Paste sent nothing.
    static var keyRowPasteMissed: KeyRowState {
      variant(keyRow) { $0.tip = pasteMissedTip }
    }

    /// ⌃ and ⌘ held once, ⌥ and ⇧ locked, so each modifier's look can be measured against the other's.
    static var keyRowLatchesA: KeyRowState {
      keyRow(latches: [.control: .once, .option: .locked, .command: .once, .shift: .locked], swapped: false)
    }

    /// ⌃ and ⌘ locked, ⌥ and ⇧ held once.
    static var keyRowLatchesB: KeyRowState {
      keyRow(latches: [.control: .locked, .option: .once, .command: .locked, .shift: .once], swapped: false)
    }

    /// The up arrow going from the joystick, lit, for the row's state ``keyRow``.
    @MainActor static var keyRowLitBeat: KeyRowBeat {
      KeyRowBeat(lit: .up, count: 1)
    }

    /// The right arrow going from the joystick a finger holds, for the row's state ``keyRow``.
    @MainActor static var keyRowHeldBeat: KeyRowBeat {
      KeyRowBeat(lit: .right, count: 1)
    }

    /// The beat a sample's keys row draws by its name: the lit sample's, the held sample's, or none.
    @MainActor static func keyRowBeat(for sample: String) -> KeyRowBeat? {
      switch sample {
      case litKeys: keyRowLitBeat
      case heldKeys: keyRowHeldBeat
      default: nil
      }
    }

    /// While input doesn't go to the Mac: dimmed, its keys taking no touch.
    static var keyRowPaused: KeyRowState {
      variant(keyRow) { $0.isEnabled = false }
    }

    /// A key of the row as it comes, by its key.
    static func keyRowCap(_ key: KeyRowKey) -> KeyRowCap {
      keyRow.cap(for: key) ?? KeyRowCap(key: key, face: .word(""), name: "")
    }

    static let keyRows = [
      PreviewSample(name: "the person’s keys", state: keyRow),
      PreviewSample(name: "⌘ once, ⇧ locked", state: keyRowLatched),
      PreviewSample(name: "the shortcut keys", state: keyRowSwapped),
      PreviewSample(name: "a hardware keyboard", state: keyRowHardware),
      PreviewSample(name: "⌃ pinned", state: keyRowPinned),
      PreviewSample(name: "paused", state: keyRowPaused),
    ]

    /// The row with every key, in the words iOS shows in English.
    static func keyRow(latches: [KeyRowKey: Latch], swapped: Bool) -> KeyRowState {
      let modifiers: [(KeyRowKey, String, String)] = [
        (.control, KeyRowSymbols.control, "Control"), (.option, KeyRowSymbols.option, "Option"),
        (.command, KeyRowSymbols.command, "Command"), (.shift, KeyRowSymbols.shift, "Shift"),
      ]
      let arrows = [
        KeyRowCap(key: .up, face: .symbol(KeyRowSymbols.up), name: "Up Arrow"),
        KeyRowCap(key: .down, face: .symbol(KeyRowSymbols.down), name: "Down Arrow"),
        KeyRowCap(key: .left, face: .symbol(KeyRowSymbols.left), name: "Left Arrow"),
        KeyRowCap(key: .right, face: .symbol(KeyRowSymbols.right), name: "Right Arrow"),
      ]
      let latched = modifiers.map { key, symbol, name in
        let latch = latches[key] ?? .off
        return KeyRowCap(key: key, face: .symbol(symbol), name: name, value: latchWords(latch), latch: latch)
      }
      let first =
        [
          KeyRowCap(key: .escape, face: .symbol(KeyRowSymbols.escape), name: "Escape"),
          KeyRowCap(key: .customize, face: .symbol(KeyRowSymbols.customize), name: "Customize Keys"),
          KeyRowCap(key: .tab, face: .symbol(KeyRowSymbols.tab), name: "Tab"),
        ] + latched + [
          KeyRowCap(key: .arrows, face: .arrows, name: "Arrows", parts: arrows),
          KeyRowCap(key: .paste, face: .symbol(KeyRowSymbols.paste), name: "Paste"),
          KeyRowCap(
            key: .more,
            face: .more,
            name: "More Keys",
            value: swapped ? "Shown" : "Hidden",
            isOn: swapped
          ),
          KeyRowCap(key: .keyboard, face: .symbol(KeyRowSymbols.keyboard), name: "Show Keyboard"),
          KeyRowCap(key: .palette, face: .symbol(KeyRowSymbols.palette), name: "Actions"),
          KeyRowCap(key: .talk, face: .symbol(KeyRowSymbols.microphone), name: "Talk"),
        ]
      let functions = (1...12)
        .map { KeyRowCap(key: .function($0), face: .word("F\($0)"), name: "F\($0)") }
      let more = [
        KeyRowCap(key: .forwardDelete, face: .symbol(KeyRowSymbols.forwardDelete), name: "Forward Delete"),
        KeyRowCap(key: .home, face: .symbol(KeyRowSymbols.home), name: "Home"),
        KeyRowCap(key: .end, face: .symbol(KeyRowSymbols.end), name: "End"),
        KeyRowCap(key: .pageUp, face: .pageArrow(up: true), name: "Page Up"),
        KeyRowCap(key: .pageDown, face: .pageArrow(up: false), name: "Page Down"),
        KeyRowCap(key: .switchApps, face: .symbol(KeyRowSymbols.switchApps), name: "Switch Apps"),
        KeyRowCap(key: .windows, face: .symbol(KeyRowSymbols.windows), name: "Windows", value: "Hidden"),
        KeyRowCap(key: .lastWindow, face: .symbol(KeyRowSymbols.lastWindow), name: "Last Window"),
        KeyRowCap(key: .spotlight, face: .symbol(KeyRowSymbols.spotlight), name: "Spotlight"),
        KeyRowCap(key: .missionControl, face: .symbol(KeyRowSymbols.missionControl), name: "Mission Control"),
        KeyRowCap(key: .appWindows, face: .symbol(KeyRowSymbols.appWindows), name: "App Windows"),
        KeyRowCap(key: .showDesktop, face: .symbol(KeyRowSymbols.showDesktop), name: "Show Desktop"),
        KeyRowCap(key: .apps, face: .symbol(KeyRowSymbols.apps), name: "Apps"),
        KeyRowCap(
          key: .notificationCenter,
          face: .symbol(KeyRowSymbols.notificationCenter),
          name: "Notification Center"
        ),
      ]
      return KeyRowState(
        caps: first + functions + more + favorites,
        left: [.palette, .talk],
        middle: [.escape, .tab, .control, .option, .command, .shift, .paste],
        right: [.more, .arrows, .keyboard],
        shortcuts: favorites.map(\.key),
        swapped: swapped
      )
    }

    /// The favorites as they come, and All Keys after them, in the words iOS shows in English.
    static let favorites = [
      command(.undo, "Undo", "⌘Z"),
      command(.copy, "Copy", "⌘C"),
      command(.selectAll, "Select All", "⌘A"),
      command(.find, "Find", "⌘F"),
      command(.switchApp, "Switch App", "⌘⇥"),
      KeyRowCap(key: .spotlight, face: .symbol(KeyRowSymbols.spotlight), name: "Spotlight"),
      command(.screenshot, "Screenshot", "⇧⌘4"),
      KeyRowCap(key: .allKeys, face: .symbol(KeyRowSymbols.allKeys), name: "All Keys"),
    ]

    /// The list of every key, as All Keys opens it.
    static var allKeys: AllKeysState {
      let row = keyRow
      let mac: [KeyRowKey] = [
        .switchApps, .windows, .lastWindow, .spotlight, .missionControl, .appWindows, .showDesktop, .apps,
        .notificationCenter,
      ]
      let moving: [KeyRowKey] = [.forwardDelete, .home, .end, .pageUp, .pageDown]
      let functions = (1...12)
        .map(KeyRowKey.function)
      let commands = allCommandItems.map { item in
        KeyRowCap(
          key: .macCommand(item.command),
          face: .symbol(item.symbol),
          name: item.name,
          value: item.spoken,
          keys: item.keys
        )
      }
      let favored = favorites.filter { $0.key != .allKeys }
      return AllKeysState(
        title: "All Keys",
        sections: [
          AllKeysSection(title: "Favorites", keys: favored, add: "Add"),
          AllKeysSection(title: "Commands", keys: commands),
          AllKeysSection(title: "Mac", keys: row.caps(mac)),
          AllKeysSection(title: "Moving", keys: row.caps(moving)),
          AllKeysSection(title: "Function Keys", keys: row.caps(functions)),
        ],
        favorites: favored.map(\.key),
        addFavorite: "Add to Favorites",
        removeFavorite: "Remove from Favorites",
        addHint: "Opens Customize Keys",
        close: "Close"
      )
    }

    // One of the Mac's commands as a key, its keys with it.
    private static func command(_ command: MacCommand, _ name: String, _ keys: String) -> KeyRowCap {
      KeyRowCap(key: .macCommand(command), face: .symbol(KeyRowSymbols.command(command)), name: name, keys: keys)
    }

    private static func latchWords(_ latch: Latch) -> String {
      switch latch {
      case .off: "Off"
      case .once: "On for the next key"
      case .locked: "Locked"
      case .held: "Held"
      }
    }
  }
#endif
