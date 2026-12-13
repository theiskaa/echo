#if DEBUG
  extension PreviewStates {
    /// The keys row as iOS shows it while the person controls the Mac: nothing latched, More's tray closed.
    static var keyRow: KeyRowState {
      keyRow(latches: [:], trayOpen: false)
    }

    /// ⌘ held for the next key and ⇧ locked.
    static var keyRowLatched: KeyRowState {
      keyRow(latches: [.command: .once, .shift: .locked], trayOpen: false)
    }

    /// More's tray open: the F-keys, the keys that move through a document and the system's, then Customize.
    static var keyRowMore: KeyRowState {
      keyRow(latches: [:], trayOpen: true)
    }

    /// ⌃ held for the next key, which a phone's middle scrolls out of view: it pins to the middle's edge.
    static var keyRowPinned: KeyRowState {
      var row = keyRow(latches: [.control: .once], trayOpen: false)
      row.middleStart = .option
      return row
    }

    /// The person's own arrangement, with a shortcut of theirs in the middle and the arrows hidden.
    static var keyRowArranged: KeyRowState {
      var row = keyRow
      let shortcut = KeyRowKey.shortcut("preview")
      row.caps.append(KeyRowCap(key: shortcut, face: .word("⌘⇧4"), name: "Screenshot", value: "⌘⇧4"))
      row.left = [.escape]
      row.middle = [.command, .shift, shortcut, .tab, .paste]
      row.right = [.more, .keyboard]
      return row
    }

    /// The row with Echo's keyboard up: the Keyboard key at the right card's end puts it away.
    static func keyRowTyping(_ row: KeyRowState) -> KeyRowState {
      var row = row
      if let keyboard = row.caps.firstIndex(where: { $0.key == .keyboard }) {
        row.caps[keyboard].face = .symbol(KeyRowSymbols.hideKeyboard)
        row.caps[keyboard].name = "Hide Keyboard"
      }
      return row
    }

    /// The tip over the row the first time its Paste is used.
    static var keyRowPasteTip: KeyRowState {
      var row = keyRow
      row.tip = KeyRowTip(
        words: "To paste without being asked, set Paste from Other Apps to Allow in Settings › Echo.",
        open: "Open Settings"
      )
      return row
    }

    /// The tip over the row when its Paste sent nothing, whose button pastes the Mac's own copy instead.
    static var keyRowPasteMissed: KeyRowState {
      var row = keyRow
      row.tip = KeyRowTip(
        words: "Its app marked the copy on this \(SampleDevice.current.name) private, so Echo doesn't send it.",
        open: "Paste from Studio",
        action: .pasteMacCopy
      )
      return row
    }

    /// ⌃ and ⌘ held once, ⌥ and ⇧ locked, so each modifier's look can be measured against the other's.
    static var keyRowLatchesA: KeyRowState {
      keyRow(latches: [.control: .once, .option: .locked, .command: .once, .shift: .locked], trayOpen: false)
    }

    /// ⌃ and ⌘ locked, ⌥ and ⇧ held once.
    static var keyRowLatchesB: KeyRowState {
      keyRow(latches: [.control: .locked, .option: .once, .command: .locked, .shift: .once], trayOpen: false)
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
      var row = keyRow
      row.isEnabled = false
      return row
    }

    /// A key of the row as it comes, by its key.
    static func keyRowCap(_ key: KeyRowKey) -> KeyRowCap {
      keyRow.caps([key]).first ?? KeyRowCap(key: key, face: .word(""), name: "")
    }

    static let keyRows = [
      PreviewSample(name: "tray closed", state: keyRow),
      PreviewSample(name: "⌘ once, ⇧ locked", state: keyRowLatched),
      PreviewSample(name: "More's tray", state: keyRowMore),
      PreviewSample(name: "⌃ pinned", state: keyRowPinned),
      PreviewSample(name: "paused", state: keyRowPaused),
    ]

    /// The row with every key, in the words iOS shows in English.
    static func keyRow(latches: [KeyRowKey: Latch], trayOpen: Bool) -> KeyRowState {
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
            value: trayOpen ? "Shown" : "Hidden",
            isOn: trayOpen
          ),
          KeyRowCap(key: .keyboard, face: .symbol(KeyRowSymbols.keyboard), name: "Show Keyboard"),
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
      let tray =
        (functions + more)
        .map(\.key) + [.customize]
      return KeyRowState(
        caps: first + functions + more,
        left: [],
        middle: [.escape, .tab, .control, .option, .shift, .command, .paste],
        right: [.more, .arrows, .keyboard],
        tray: tray,
        trayOpen: trayOpen
      )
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
