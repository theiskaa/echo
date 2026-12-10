#if DEBUG
  extension PreviewStates {
    /// The keys row as the iPad shows it while the person controls the Mac: nothing latched, its first page.
    static var keyRow: KeyRowState {
      keyRow(latches: [:], page: 0)
    }

    /// ⌘ held for the next key and ⇧ locked.
    static var keyRowLatched: KeyRowState {
      keyRow(latches: [.command: .once, .shift: .locked], page: 0)
    }

    /// More's first page: the keys that didn't fit, then the F-keys.
    static var keyRowMore: KeyRowState {
      keyRow(latches: [:], page: 1)
    }

    /// While input doesn't go to the Mac: dimmed, its keys taking no touch.
    static var keyRowPaused: KeyRowState {
      var row = keyRow
      row.isEnabled = false
      return row
    }

    static let keyRows = [
      PreviewSample(name: "first page", state: keyRow),
      PreviewSample(name: "⌘ once, ⇧ locked", state: keyRowLatched),
      PreviewSample(name: "More's page", state: keyRowMore),
      PreviewSample(name: "paused", state: keyRowPaused),
    ]

    /// The row with every key, in the words the iPad shows in English.
    static func keyRow(latches: [KeyRowKey: Latch], page: Int) -> KeyRowState {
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
      let latched = modifiers.map { key, glyph, name in
        let latch = latches[key] ?? .off
        return KeyRowCap(key: key, face: .glyph(glyph), name: name, value: latchWords(latch), latch: latch)
      }
      let first =
        [
          KeyRowCap(key: .escape, face: .word("esc"), name: "Escape"),
          KeyRowCap(key: .tab, face: .word("tab"), name: "Tab"),
        ] + latched + arrows + [
          KeyRowCap(key: .arrows, face: .arrows, name: "Arrows", parts: arrows),
          KeyRowCap(key: .paste, face: .paste, name: ""),
          KeyRowCap(key: .more, face: .symbol(KeyRowSymbols.more), name: "More Keys", value: "Page \(page + 1) of 3"),
        ]
      let functions = (1...12)
        .map { KeyRowCap(key: .function($0), face: .word("F\($0)"), name: "F\($0)") }
      let more = [
        KeyRowCap(key: .forwardDelete, face: .glyph(KeyRowSymbols.forwardDelete), name: "Forward Delete"),
        KeyRowCap(key: .home, face: .word("home"), name: "Home"),
        KeyRowCap(key: .end, face: .word("end"), name: "End"),
        KeyRowCap(key: .pageUp, face: .word("page up"), name: "Page Up"),
        KeyRowCap(key: .pageDown, face: .word("page down"), name: "Page Down"),
        KeyRowCap(key: .switchApps, face: .symbol(KeyRowSymbols.switchApps), name: "Switch Apps"),
        KeyRowCap(key: .spotlight, face: .symbol(KeyRowSymbols.spotlight), name: "Spotlight"),
      ]
      return KeyRowState(caps: first, more: functions + more, page: page)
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
