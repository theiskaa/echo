#if DEBUG
  extension PreviewStates {
    /// The command palette while the person controls the Mac, opened by touch, nothing typed: Send Files… and Actual
    /// Size run lately, first.
    static var palette: PaletteState {
      paletteState(
        recent: [.sendFiles, .actualSize],
        files: sendRows() + [bringCopied],
        control: giveBackControl,
        chosen: .sendFiles
      )
    }

    /// The command palette opened with ⌃⌘K, "sen" typed: Send Files… lit for Return.
    static let paletteSearching = variant(paletteTyping) { state in
      state.query = "sen"
      state.hints = []
      state.sections = [PaletteSection(title: nil, rows: sendRows(matched: 0..<3))]
    }

    /// The command palette with "xyz" typed, which nothing matches.
    static let paletteNoMatch = variant(paletteTyping) { state in
      state.query = "xyz"
      state.hints = []
      state.sections = []
      state.chosen = nil
      state.empty = "No actions match “xyz”"
    }

    /// The window while the person controls the Mac, the command palette open over it, as each palette sample.
    static var mobilePalettes: [PreviewSample<MobileMainState>] {
      let samples = [
        ("palette", mobileControlling, palette),
        ("palette-searching", mobileControlling, paletteSearching),
        ("palette-typing", mobileControlling, paletteTyping),
        ("palette-no-match", mobileControlling, paletteNoMatch),
        ("palette-watching", mobileWatching, paletteWatching),
        ("palette-watching-typing", mobileWatching, paletteWatchingTyping),
        ("palette-reconnecting", mobileShowing(mobilePaused), paletteReconnecting),
        ("palette-home", mobileHome, paletteHome),
      ]
      return samples.map { name, window, palette in
        PreviewSample(name: name, state: variant(window) { $0.palette = palette })
      }
    }

    /// The command palette opened with ⌘K from the list of Macs, no Mac open: Settings… run lately, first and lit, the
    /// file rows greyed under one reason.
    static var paletteHome: PaletteState {
      PaletteState(
        title: "Actions",
        prompt: "Search Actions",
        close: "Close",
        clear: "Clear",
        sections: [
          PaletteSection(
            title: "Recent",
            rows: [PaletteRow(action: .settings, title: "Settings…", symbol: "gear", keys: "⌘,")]
          ),
          PaletteSection(
            title: "Files",
            rows: sendRows(reason: "Open a device"),
            reason: "Open a device to send files or photos"
          ),
          PaletteSection(
            title: "Echo",
            rows: [PaletteRow(action: .gestures, title: "Gestures", symbol: "hand.draw")]
          ),
        ],
        chosen: .settings,
        hints: hints,
        typing: true
      )
    }

    /// The keys at the foot, for a hardware keyboard.
    static var hints: [PaletteHint] {
      [
        PaletteHint(word: "Run", keys: "↩\u{FE0E}"),
        PaletteHint(word: "Close", keys: "esc"),
        PaletteHint(word: "While controlling", keys: "⌃⌘K"),
      ]
    }

    /// The command palette opened with ⌘K, nothing typed yet: its field has the keys, the first row selected.
    static let paletteTyping = variant(palette) { $0.typing = true }

    private static func sendRows(reason: String? = nil, matched: Range<Int>? = nil) -> [PaletteRow] {
      let files = reason.map { "\($0) to send files" }
      let photos = reason.map { "\($0) to send photos" }
      return [
        PaletteRow(action: .sendFiles, title: "Send Files…", symbol: "doc", reason: files, matched: matched),
        PaletteRow(action: .sendPhotos, title: "Send Photos…", symbol: "photo", reason: photos, matched: matched),
      ]
    }

    private static let bringCopied = PaletteRow(
      action: .bringCopied,
      title: "Bring What Everly’s MacBook Pro Copied",
      symbol: "square.and.arrow.down"
    )

    static let paletteWatching = paletteState(
      files: sendRows(reason: "Take control") + [
        variant(bringCopied) { $0.reason = "Take control to bring what was copied" }
      ],
      filesReason: "Take control to send or bring files",
      control: PaletteRow(action: .toggleControl, title: "Take Control", symbol: "cursorarrow", keys: "⌘/"),
      keys: true,
      chosen: .toggleControl
    )

    static let paletteWatchingTyping = variant(paletteWatching) { $0.typing = true }

    static var paletteReconnecting: PaletteState {
      let reason = "Back when Everly’s MacBook Pro reconnects"
      let files = sendRows() + [bringCopied]
      return paletteState(
        files: files.map { row in variant(row) { $0.reason = reason } },
        filesReason: reason,
        control: variant(giveBackControl) { $0.reason = reason },
        chosen: .toggleKeys
      )
    }

    private static let giveBackControl = PaletteRow(
      action: .toggleControl,
      title: "Give Back Control",
      symbol: "eye",
      keys: "⌘/"
    )

    private static func paletteState(
      recent: [PaletteAction] = [],
      files: [PaletteRow],
      filesReason: String? = nil,
      control: PaletteRow,
      keys: Bool = false,
      chosen: PaletteAction
    ) -> PaletteState {
      let visit = [
        control,
        PaletteRow(action: .showDisplay(1), title: "Show Studio Display", symbol: "display"),
        PaletteRow(action: .actualSize, title: "Actual Size", symbol: "1.magnifyingglass", keys: keys ? "⌘1" : nil),
        PaletteRow(action: .toggleStats, title: "Show Stats", symbol: "waveform.path.ecg", keys: keys ? "⌘I" : nil),
        PaletteRow(action: .toggleSound, title: "Hear Everly’s MacBook Pro", symbol: "speaker.wave.2"),
        PaletteRow(action: .toggleKeys, title: "Hide Keys", symbol: KeyRowSymbols.keysRow),
        PaletteRow(action: .customizeKeys, title: "Customize Keys…", symbol: "slider.horizontal.3"),
        PaletteRow(action: .switchPointing, title: "Use Touch", symbol: "hand.point.up.left"),
        PaletteRow(action: .disconnect, title: "Disconnect", symbol: "xmark"),
      ]
      let echo = [
        PaletteRow(action: .gestures, title: "Gestures", symbol: "hand.draw"),
        PaletteRow(action: .settings, title: "Settings…", symbol: "gear", keys: keys ? "⌘," : nil),
        PaletteRow(action: .openAnotherMac, title: "Open Another Device…", symbol: "laptopcomputer"),
      ]
      let all = files + visit + echo
      let lately = recent.compactMap { action in all.first { $0.action == action } }
      let rest = { (rows: [PaletteRow]) in rows.filter { !recent.contains($0.action) } }
      let sections = [
        PaletteSection(title: "Recent", rows: lately),
        PaletteSection(title: "Files", rows: rest(files), reason: filesReason),
        PaletteSection(title: "This visit", rows: rest(visit)),
        PaletteSection(title: "Echo", rows: rest(echo)),
      ]
      return PaletteState(
        title: "Actions",
        prompt: "Search Actions",
        close: "Close",
        clear: "Clear",
        sections: sections.filter { !$0.rows.isEmpty },
        chosen: chosen,
        hints: hints
      )
    }
  }
#endif
