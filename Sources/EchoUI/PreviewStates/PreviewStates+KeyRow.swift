#if DEBUG
  extension PreviewStates {
    /// The keys row as the iPad shows it while the person controls the Mac: nothing latched, its first page.
    static var keyRow: KeyRowState {
      KeyRowState(caps: keyRowCaps(latches: [:], page: 0, pages: 3))
    }

    /// ⌘ held for the next key and ⇧ locked.
    static var keyRowLatched: KeyRowState {
      KeyRowState(caps: keyRowCaps(latches: [.command: .once, .shift: .locked], page: 0, pages: 3))
    }

    /// More's first page: the keys that didn't fit, then the F-keys.
    static var keyRowMore: KeyRowState {
      KeyRowState(caps: keyRowCaps(latches: [:], page: 1, pages: 3), page: 1)
    }

    /// While the picture is paused: dimmed, its keys taking no touch.
    static var keyRowPaused: KeyRowState {
      KeyRowState(caps: keyRowCaps(latches: [:], page: 0, pages: 3), isEnabled: false)
    }

    static let keyRows = [
      PreviewSample(name: "first page", state: keyRow),
      PreviewSample(name: "⌘ once, ⇧ locked", state: keyRowLatched),
      PreviewSample(name: "More's page", state: keyRowMore),
      PreviewSample(name: "paused", state: keyRowPaused),
    ]

    /// Every key of the row, in the words the iPad shows in English.
    static func keyRowCaps(latches: [KeyRowKey: Latch], page: Int, pages: Int) -> [KeyRowCap] {
      let modifiers: [(KeyRowKey, String, String)] = [
        (.control, "⌃", "Control"), (.option, "⌥", "Option"), (.command, "⌘", "Command"), (.shift, "⇧", "Shift"),
      ]
      let arrows = [
        KeyRowCap(key: .up, face: .symbol("arrow.up"), name: "Up Arrow"),
        KeyRowCap(key: .down, face: .symbol("arrow.down"), name: "Down Arrow"),
        KeyRowCap(key: .left, face: .symbol("arrow.left"), name: "Left Arrow"),
        KeyRowCap(key: .right, face: .symbol("arrow.right"), name: "Right Arrow"),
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
          KeyRowCap(key: .paste, face: .paste, name: "Paste"),
          KeyRowCap(key: .more, face: .symbol("ellipsis"), name: "More Keys", value: "Page \(page + 1) of \(pages)"),
        ]
      let functions = (1...12)
        .map { KeyRowCap(key: .function($0), face: .word("F\($0)"), name: "F\($0)") }
      let more = [
        KeyRowCap(key: .forwardDelete, face: .glyph("⌦"), name: "Forward Delete"),
        KeyRowCap(key: .home, face: .word("home"), name: "Home"),
        KeyRowCap(key: .end, face: .word("end"), name: "End"),
        KeyRowCap(key: .pageUp, face: .word("page up"), name: "Page Up"),
        KeyRowCap(key: .pageDown, face: .word("page down"), name: "Page Down"),
        KeyRowCap(key: .switchApps, face: .symbol("square.on.square"), name: "Switch Apps"),
        KeyRowCap(key: .spotlight, face: .symbol("magnifyingglass"), name: "Spotlight"),
      ]
      return first + functions + more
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
