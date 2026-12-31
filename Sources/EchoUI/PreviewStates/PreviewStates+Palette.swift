#if DEBUG
  import SwiftUI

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

    /// An app's icon as a Mac sends one, made up: a tile in a colour of its own with the margin a Mac's icons have.
    @MainActor
    static func appIcon(for thing: MacThing) -> CGImage? {
      let colours: [Color] = [.blue, .orange, .teal]
      let tile = RoundedRectangle(cornerRadius: PaletteLayout.symbol / 4, style: .continuous)
        .fill(colours[Int(thing.number) % colours.count].gradient)
        .padding(Spacing.xxs)
        .frame(width: PaletteLayout.symbol, height: PaletteLayout.symbol)
      let renderer = ImageRenderer(content: tile)
      renderer.scale = 3
      return renderer.cgImage
    }

    /// The first window or app the palette shows without its icon.
    static func awaitsIcon(_ palette: PaletteState) -> MacThing? {
      palette.rows.filter { $0.icon == nil }
        .compactMap { row in if case .mac(let thing) = row.action { thing } else { nil } }
        .first { $0.kind != .command }
    }

    /// The command palette with "xyz" typed, which nothing matches.
    static let paletteNoMatch = variant(paletteTyping) { state in
      state.query = "xyz"
      state.hints = []
      state.sections = []
      state.chosen = nil
      state.empty = "Nothing matches “xyz”"
    }

    // What runs a row of something the Mac named.
    private static func mac(_ kind: MacThing.Kind, _ number: UInt32) -> PaletteAction {
      .mac(MacThing(kind: kind, ask: 1, number: number))
    }

    /// The command palette just opened while the person controls a Mac that names what it can open: under Recent, the
    /// windows behind the one in front there, then an app opened lately that has none.
    static let paletteOnMac = variant(paletteTyping) { state in
      state.prompt = searchesMac
      state.hints = []
      let windows = [("Winter in Alpstein", "Safari"), ("Packing list", "Notes"), ("Walks.numbers", "Numbers")]
      let rows = windows.enumerated()
        .map { place, window in
          PaletteRow(
            action: mac(.window(display: 1), UInt32(place)),
            title: window.0,
            detail: window.1,
            symbol: "macwindow"
          )
        }
      let calendar = PaletteRow(action: mac(.app, 1), title: "Calendar", symbol: "app")
      state.sections.insert(PaletteSection(title: "On Everly’s MacBook Pro", rows: rows + [calendar]), at: 1)
      state.awaitsIcon = awaitsIcon(state)
    }

    private static let searchesMac = "Search Actions and Everly’s MacBook Pro"

    /// The command palette with "s" typed while the person controls a Mac that names what it can open: its windows, its
    /// apps and the menu commands of the app in front there, then Echo's own rows.
    static let paletteMac = variant(paletteTyping) { state in
      let first = 0..<1
      state.prompt = searchesMac
      state.query = "s"
      state.hints = []
      state.sections = [
        PaletteSection(
          title: nil,
          rows: [
            PaletteRow(
              action: mac(.window(display: 1), 1),
              title: "Winter in Alpstein",
              detail: "Safari",
              symbol: "macwindow"
            ),
            PaletteRow(
              action: mac(.window(display: 1), 2),
              title: "Summary of the walks we planned for the last week of August, second draft",
              detail: "Pages",
              symbol: "macwindow",
              matched: first
            ),
            PaletteRow(action: mac(.app, 1), title: "Safari", symbol: "app", matched: first),
            PaletteRow(
              action: mac(.command, 1),
              title: "Save As…",
              detail: "File",
              symbol: "filemenu.and.selection",
              keys: "⇧⌘S",
              matched: first
            ),
            PaletteRow(
              action: mac(.command, 2),
              title: "Show All Tabs",
              detail: "View › Tabs",
              symbol: "filemenu.and.selection",
              keys: "⇧⌘\\",
              matched: first
            ),
          ] + sendRows(matched: first)
        )
      ]
      state.chosen = state.rows.first?.action
      state.awaitsIcon = awaitsIcon(state)
    }

    /// The window while the person controls the Mac, the command palette open over it, as each palette sample.
    static var mobilePalettes: [PreviewSample<MobileMainState>] {
      let samples = [
        ("palette", mobileControlling, palette),
        ("palette-searching", mobileControlling, paletteSearching),
        ("palette-mac", mobileControlling, paletteMac),
        ("palette-on-mac", mobileControlling, paletteOnMac),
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
      let controls = control == giveBackControl
      let visit = [
        control,
        PaletteRow(action: .showDisplay(1), title: "Show Studio Display", symbol: "display"),
        controls ? PaletteRow(action: .lastWindow, title: "Last Window", symbol: KeyRowSymbols.lastWindow) : nil,
        PaletteRow(action: .actualSize, title: "Actual Size", symbol: "1.magnifyingglass", keys: keys ? "⌘1" : nil),
        PaletteRow(action: .toggleStats, title: "Show Stats", symbol: "waveform.path.ecg", keys: keys ? "⌘I" : nil),
        PaletteRow(action: .toggleSound, title: "Hear Everly’s MacBook Pro", symbol: "speaker.wave.2"),
        PaletteRow(action: .toggleKeys, title: "Hide Keys", symbol: KeyRowSymbols.keysRow),
        PaletteRow(action: .customizeKeys, title: "Customize Keys…", symbol: "slider.horizontal.3"),
        PaletteRow(action: .switchPointing, title: "Use Touch", symbol: "hand.point.up.left"),
        PaletteRow(action: .disconnect, title: "Disconnect", symbol: "xmark"),
      ]
      .compactMap(\.self)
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
