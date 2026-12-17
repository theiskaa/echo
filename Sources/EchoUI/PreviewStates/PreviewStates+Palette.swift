#if DEBUG
  extension PreviewStates {
    /// The command palette while the person controls Studio, opened by touch, nothing typed: Send Files… and Actual
    /// Size run lately, first.
    static var palette: PaletteState {
      paletteState(
        recent: [.sendFiles, .actualSize],
        files: [
          PaletteRow(action: .sendFiles, title: "Send Files…", symbol: "doc"),
          PaletteRow(action: .sendPhotos, title: "Send Photos…", symbol: "photo"),
          PaletteRow(action: .bringCopied, title: "Bring What Studio Copied", symbol: "square.and.arrow.down"),
        ],
        control: PaletteRow(action: .toggleControl, title: "Give Back Control", symbol: "eye", keys: "⌘/"),
        chosen: .sendFiles
      )
    }

    /// The command palette opened with ⌃⌘K, "sen" typed: Send Files… lit for Return.
    static var paletteSearching: PaletteState {
      var state = palette
      state.query = "sen"
      state.typing = true
      // Typed on the on-screen keyboard, so no hardware keyboard's hints.
      state.hints = []
      state.sections = [
        PaletteSection(
          title: nil,
          rows: [
            PaletteRow(action: .sendFiles, title: "Send Files…", symbol: "doc", matched: 0..<3),
            PaletteRow(action: .sendPhotos, title: "Send Photos…", symbol: "photo", matched: 0..<3),
          ]
        )
      ]
      return state
    }

    /// The command palette with "xyz" typed, which nothing matches.
    static var paletteNoMatch: PaletteState {
      var state = palette
      state.query = "xyz"
      state.typing = true
      state.hints = []
      state.sections = []
      state.chosen = nil
      state.empty = "No actions match “xyz”"
      return state
    }

    /// The window while the person controls Studio, the command palette open over it, as each palette sample.
    static var mobilePalettes: [PreviewSample<MobileMainState>] {
      [
        PreviewSample(name: "palette", state: mobileWithPalette(mobileControlling, palette)),
        PreviewSample(name: "palette-searching", state: mobileWithPalette(mobileControlling, paletteSearching)),
        PreviewSample(name: "palette-typing", state: mobileWithPalette(mobileControlling, paletteTyping)),
        PreviewSample(name: "palette-no-match", state: mobileWithPalette(mobileControlling, paletteNoMatch)),
        PreviewSample(name: "palette-watching", state: mobileWithPalette(mobileWatching, paletteWatching)),
        PreviewSample(
          name: "palette-watching-typing",
          state: mobileWithPalette(mobileWatching, paletteWatchingTyping)
        ),
        PreviewSample(
          name: "palette-reconnecting",
          state: mobileWithPalette(mobileShowing(mobilePaused), paletteReconnecting)
        ),
        PreviewSample(name: "palette-home", state: mobileWithPalette(mobileHome, paletteHome)),
      ]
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
            rows: [
              PaletteRow(action: .sendFiles, title: "Send Files…", symbol: "doc", reason: "Open a Mac to send files"),
              PaletteRow(
                action: .sendPhotos,
                title: "Send Photos…",
                symbol: "photo",
                reason: "Open a Mac to send photos"
              ),
            ],
            reason: "Open a Mac to send files or photos"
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
    static var paletteTyping: PaletteState {
      var state = palette
      state.typing = true
      return state
    }

    private static func mobileWithPalette(_ window: MobileMainState, _ palette: PaletteState) -> MobileMainState {
      var state = window
      state.palette = palette
      return state
    }

    /// The command palette while the person watches Studio: what needs control greyed under why.
    static var paletteWatching: PaletteState {
      paletteState(
        files: [
          PaletteRow(action: .sendFiles, title: "Send Files…", symbol: "doc", reason: "Take control to send files"),
          PaletteRow(
            action: .sendPhotos,
            title: "Send Photos…",
            symbol: "photo",
            reason: "Take control to send photos"
          ),
          PaletteRow(
            action: .bringCopied,
            title: "Bring What Studio Copied",
            symbol: "square.and.arrow.down",
            reason: "Take control to bring what was copied"
          ),
        ],
        filesReason: "Take control to send or bring files",
        control: PaletteRow(action: .toggleControl, title: "Take Control", symbol: "cursorarrow", keys: "⌘/"),
        keys: true,
        chosen: .toggleControl
      )
    }

    /// The command palette opened with ⌘K while the person watches Studio: Take Control lit, under the greyed rows.
    static var paletteWatchingTyping: PaletteState {
      var state = paletteWatching
      state.typing = true
      return state
    }

    /// The command palette while the link to Studio is tried again.
    static var paletteReconnecting: PaletteState {
      let reason = "Back when Studio reconnects"
      return paletteState(
        files: [
          PaletteRow(action: .sendFiles, title: "Send Files…", symbol: "doc", reason: reason),
          PaletteRow(action: .sendPhotos, title: "Send Photos…", symbol: "photo", reason: reason),
          PaletteRow(
            action: .bringCopied,
            title: "Bring What Studio Copied",
            symbol: "square.and.arrow.down",
            reason: reason
          ),
        ],
        filesReason: reason,
        control: PaletteRow(
          action: .toggleControl,
          title: "Give Back Control",
          symbol: "eye",
          keys: "⌘/",
          reason: reason
        ),
        chosen: .toggleKeys
      )
    }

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
        PaletteRow(action: .toggleSound, title: "Hear Studio", symbol: "speaker.wave.2"),
        PaletteRow(action: .toggleKeys, title: "Hide Keys", symbol: KeyRowSymbols.keysRow),
        PaletteRow(action: .customizeKeys, title: "Customize Keys…", symbol: "slider.horizontal.3"),
        PaletteRow(action: .switchPointing, title: "Use Touch", symbol: "hand.point.up.left"),
        PaletteRow(action: .disconnect, title: "Disconnect", symbol: "xmark"),
      ]
      let echo = [
        PaletteRow(action: .gestures, title: "Gestures", symbol: "hand.draw"),
        PaletteRow(action: .settings, title: "Settings…", symbol: "gear", keys: keys ? "⌘," : nil),
        PaletteRow(action: .openAnotherMac, title: "Open Another Mac…", symbol: "laptopcomputer"),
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
