import EchoModel
import Foundation

/// The command palette from the open visit and the window: the actions run lately, the windows and apps to go to on the
/// Mac visited, then Files, This visit and Echo, each row greyed under its reason while it can't run now and a section
/// none of whose rows can say why once, narrowed to what the person typed, best first, the letters matched marked, the
/// chosen row lit for Return. Pure.
package enum PalettePresenter {
  /// The palette's state.
  ///
  /// - Parameter facts: The visit, the window's items, the keys, the actions run lately, what was typed and the row
  ///   chosen.
  /// - Returns: What it draws: sections with no row left out, and the row Return runs, the one chosen while it still
  ///   shows and runs, else the first that runs, but Disconnect before anything is typed.
  package static func state(_ facts: PaletteFacts) -> PaletteState {
    let sending: [PaletteRow] =
      switch facts.here {
      case .mac: []
      case .iPad, .iPhone: files(facts.visit)
      }
    let all = [
      PaletteSection(title: PaletteWords.files, rows: sending),
      PaletteSection(title: PaletteWords.visit, rows: visit(facts)),
      PaletteSection(title: PaletteWords.echo, rows: echo(facts)),
    ]
    let query = facts.query.trimmingCharacters(in: .whitespacesAndNewlines)
    let listed = arranged(all, facts)
    let sections = query.isEmpty ? listed.map(reasoned) : narrowed(all, facts, to: query)
    let runs = sections.flatMap(\.rows)
      .filter(\.runs)
      .map(\.action)
    // Return on a palette just opened never ends the visit: Disconnect is lit first only once searched for.
    let first = query.isEmpty ? runs.first { $0 != .disconnect } : runs.first
    let chosen = facts.chosen.flatMap { runs.contains($0) ? $0 : nil } ?? first
    return PaletteState(
      title: PaletteWords.title,
      prompt: prompt(facts.visit),
      shortPrompt: PaletteWords.prompt,
      close: PaletteWords.close,
      clear: PaletteWords.clear,
      query: facts.query,
      sections: sections,
      chosen: chosen,
      empty: sections.isEmpty ? PaletteWords.noMatch(query) : nil,
      hints: facts.hardwareKeyboard ? PaletteWords.hints : [],
      typing: facts.typing,
      softKeyboard: !facts.hardwareKeyboard,
      awaitsIcon: awaitsIcon(sections, facts.visit)
    )
  }

  // What the field says it searches: the Mac visited too, once it said what it can open.
  private static func prompt(_ visit: PaletteVisit?) -> String {
    guard let visit, visit.standing == .controlling, visit.named.answers else {
      return PaletteWords.prompt
    }
    return PaletteWords.prompt(with: visit.name)
  }

  /// The row chosen after the person moved the choice with the keyboard's arrows: among the rows that run, in the
  /// order they show, never past the first or the last.
  ///
  /// - Parameters:
  ///   - state: The palette as it shows.
  ///   - step: Rows down, or up for a negative step.
  /// - Returns: The row chosen; nil while none runs.
  package static func chosen(after state: PaletteState, step: Int) -> PaletteAction? {
    let runs = state.rows
      .filter(\.runs)
      .map(\.action)
    guard !runs.isEmpty else {
      return nil
    }
    let now = state.chosen.flatMap { runs.firstIndex(of: $0) } ?? .zero
    return runs[min(max(now + step, .zero), runs.count - 1)]
  }

  // With nothing typed: the actions run lately that run now first, at most ``PaletteRecents/most``, under Recent, then
  // the Mac's windows and apps, under its name, then the sections with any row left, those rows each shown once. The
  // Mac's stand under Recent, so its answer, coming late, never moves the row lit as the palette opened.
  private static func arranged(_ sections: [PaletteSection], _ facts: PaletteFacts) -> [PaletteSection] {
    let rows = sections.flatMap(\.rows)
    let recent = facts.recents.compactMap { action in rows.first { $0.action == action && $0.runs } }
      .prefix(PaletteRecents.most)
    let taken = Set(recent.map(\.action))
    let rest = sections.map { section in
      PaletteSection(title: section.title, rows: section.rows.filter { !taken.contains($0.action) })
    }
    var head = [PaletteSection(title: PaletteWords.recent, rows: Array(recent))]
    if let mac = facts.visit?.name {
      head.append(PaletteSection(title: PaletteWords.on(mac), rows: lately(facts)))
    }
    let listed = head + rest
    return listed.filter { !$0.rows.isEmpty }
  }

  // A section none of whose rows runs says why once: Files in its own words where its rows' differ, with no Mac open;
  // any other where its rows share one reason.
  private static func reasoned(_ section: PaletteSection) -> PaletteSection {
    guard section.rows.allSatisfy({ !$0.runs }) else {
      return section
    }
    var section = section
    let reasons = Set(section.rows.compactMap(\.reason))
    if section.title == PaletteWords.files, reasons.count > 1 {
      section.reason = PaletteWords.openToUseFiles
    } else if reasons.count == 1 {
      section.reason = reasons.first
    }
    return section
  }

  // With something typed, one list with no header of every row that matches, best first (``PaletteMatch``), the
  // letters matched marked, or none. In each rank what was opened or run lately comes first, then the rest, and in both
  // what the Mac visited names stands before Echo's own.
  private static func narrowed(
    _ sections: [PaletteSection],
    _ facts: PaletteFacts,
    to query: String
  ) -> [PaletteSection] {
    let match = PaletteMatch(query)
    let rows = sections.flatMap(\.rows)
    let own = match.best(rows) {
      [$0.title]
    } lately: {
      facts.recents.firstIndex(of: $0.action)
    }
    .map { place, order in
      var row = rows[place]
      row.matched = match.letters(row.title)
      return (row: row, order: order)
    }
    let all = named(facts, matching: match) + own
    let found = all.indices.sorted { (all[$0].order, $0) < (all[$1].order, $1) }
      .map { all[$0].row }
    return found.isEmpty ? [] : [PaletteSection(title: nil, rows: found)]
  }

  // Send Files…, Send Photos… and Bring What … Copied: watching or controlling, as files saved need no control and
  // Echo takes control for those placed and for a bring, where the person sees it (``SendRule``); not where control
  // couldn't be taken by hand.
  private static func files(_ visit: PaletteVisit?) -> [PaletteRow] {
    guard let visit else {
      return [
        PaletteRow(
          action: .sendFiles,
          title: PaletteWords.sendFiles,
          symbol: PaletteSymbols.sendFiles,
          reason: PaletteWords.openToSendFiles
        ),
        PaletteRow(
          action: .sendPhotos,
          title: PaletteWords.sendPhotos,
          symbol: PaletteSymbols.sendPhotos,
          reason: PaletteWords.openToSendPhotos
        ),
      ]
    }
    let held = SendRule.refuses(visit.standing) ? reason(visit, needsControl: true) : nil
    return [
      PaletteRow(action: .sendFiles, title: PaletteWords.sendFiles, symbol: PaletteSymbols.sendFiles, reason: held),
      PaletteRow(action: .sendPhotos, title: PaletteWords.sendPhotos, symbol: PaletteSymbols.sendPhotos, reason: held),
      PaletteRow(
        action: .bringCopied,
        title: PaletteWords.bring(visit.name),
        symbol: PaletteSymbols.bring,
        reason: held
      ),
    ]
  }

  // The visit's own rows, as the bar and the View menu hold them, with no visit none.
  private static func visit(_ facts: PaletteFacts) -> [PaletteRow] {
    guard let visit = facts.visit else {
      return []
    }
    let viewer = visit.viewer
    let picture = reason(visit, needsControl: false)
    var rows = [
      PaletteRow(
        action: .toggleControl,
        title: viewer.controlTitle,
        symbol: viewer.controlling ? PaletteSymbols.giveBack : PaletteSymbols.take,
        keys: facts.shortcut.shown,
        reason: visit.standing == .controlling ? nil : reason(visit, needsControl: true)
      )
    ]
    rows += visit.displays.filter { $0.id != visit.shownDisplay }
      .map { display in
        PaletteRow(
          action: .showDisplay(display.id),
          title: PaletteWords.show(display.name),
          symbol: PaletteSymbols.display,
          reason: picture
        )
      }
    if visit.standing == .controlling, visit.named.namesWindows {
      rows.append(
        PaletteRow(action: .lastWindow, title: KeyRowKeyWords.lastWindow, symbol: PaletteSymbols.lastWindow)
      )
    }
    rows += pictureRows(facts, viewer, reason: picture)
    rows.append(
      PaletteRow(
        action: .toggleStats,
        title: viewer.statsTitle,
        symbol: PaletteSymbols.stats,
        keys: keys(MenuKeys.stats, facts),
        reason: picture
      )
    )
    if let sound = viewer.soundTitle {
      rows.append(
        PaletteRow(
          action: .toggleSound,
          title: sound,
          symbol: viewer.soundHears == false ? PaletteSymbols.mute : PaletteSymbols.hear
        )
      )
    }
    if let items = facts.items {
      rows += keysRows(items)
    }
    if facts.talks {
      rows.append(PaletteRow(action: .talk, title: KeyRowKeyWords.talk, symbol: PaletteSymbols.talk))
    }
    rows.append(PaletteRow(action: .disconnect, title: visit.leave, symbol: PaletteSymbols.disconnect))
    return rows
  }

  // The ways to see the picture: Fit and Actual Size where they would change it, and Full Screen.
  private static func pictureRows(
    _ facts: PaletteFacts,
    _ viewer: ViewerMenuState,
    reason: String?
  ) -> [PaletteRow] {
    var rows: [PaletteRow] = []
    if viewer.scale != .fit || viewer.zoom.between {
      rows.append(
        PaletteRow(
          action: .fit,
          title: MenuBarWords.fit,
          symbol: PaletteSymbols.fit,
          keys: keys(MenuKeys.fit, facts),
          reason: reason
        )
      )
    }
    if viewer.scale != .actual || viewer.zoom.between {
      rows.append(
        PaletteRow(
          action: .actualSize,
          title: MenuBarWords.actualSize,
          symbol: PaletteSymbols.actualSize,
          keys: keys(MenuKeys.actualSize, facts),
          reason: reason
        )
      )
    }
    if let fullScreen = facts.items?.fullScreen, let symbol = facts.items?.fullScreenSymbol {
      rows.append(
        PaletteRow(
          action: .fullScreen,
          title: fullScreen,
          symbol: symbol,
          keys: keys(MenuKeys.fullScreen, facts),
          reason: reason
        )
      )
    }
    return rows
  }

  // Show Keys or Hide Keys, Customize Keys, the keyboard's item and the way to point, as the View menu has them.
  private static func keysRows(_ items: WindowItemsState) -> [PaletteRow] {
    var rows = [PaletteRow(action: .toggleKeys, title: items.keys, symbol: KeyRowSymbols.keysRow)]
    if let keyboard = items.keyboard {
      rows.append(PaletteRow(action: .toggleKeyboard, title: keyboard, symbol: items.keyboardSymbol))
    }
    rows.append(PaletteRow(action: .customizeKeys, title: items.customize, symbol: KeyRowSymbols.customize))
    if let pointing = items.pointing {
      rows.append(PaletteRow(action: .switchPointing, title: pointing.title, symbol: pointing.symbol))
    }
    return rows
  }

  // Settings, the way to add a Mac where it would change anything and, with no visit open, a look for the Macs; on an
  // iPad and an iPhone also Gestures and, with a visit open, the way to another Mac. Where this device's key can't be
  // read no look begins, and an iPad or an iPhone can't add a Mac either; a Mac's own page for that says why.
  private static func echo(_ facts: PaletteFacts) -> [PaletteRow] {
    let settings = PaletteRow(
      action: .settings,
      title: MenuBarWords.settings,
      symbol: PaletteSymbols.settings,
      keys: keys(MenuKeys.settings, facts)
    )
    let add = PaletteRow(
      action: .addMac,
      title: PaletteWords.addMac(facts.here),
      symbol: PaletteSymbols.addMac(facts.here),
      keys: keys(MenuKeys.addMac, facts)
    )
    let look = facts.looking.map { looking in
      PaletteRow(
        action: .lookAgain,
        title: MacWords.lookAgain,
        symbol: PaletteSymbols.lookAgain,
        keys: keys(MenuKeys.lookAgain, facts),
        reason: looking ? MacWords.lookingAgain : nil
      )
    }
    let gestures = PaletteRow(action: .gestures, title: PaletteWords.gestures, symbol: PaletteSymbols.gestures)
    let another = PaletteRow(
      action: .openAnotherMac,
      title: PaletteWords.openAnother,
      symbol: PaletteSymbols.openAnother
    )
    let home = facts.visit == nil
    let adds = facts.addsMac ? add : nil
    let rows: [PaletteRow?] =
      switch facts.here {
      case .mac: [settings, adds, home ? look : nil]
      case .iPad, .iPhone: [gestures, settings, look == nil ? nil : adds, home ? look : another]
      }
    return rows.compactMap(\.self)
  }

  // Why a row can't run where the visit stands: before the Mac let this device in or sent its picture, and, for a row
  // that needs control, while the link is tried again, the Mac is locked or it doesn't let this device control it; nil
  // while it can. The picture's own rows run on a picture a reconnect paused, as its bar's controls do.
  private static func reason(_ visit: PaletteVisit, needsControl: Bool) -> String? {
    switch visit.standing {
    case .opening: PaletteWords.lettingIn(visit.name)
    case .noPicture: MacMenuWords.paused
    case .reconnecting: needsControl ? PaletteWords.reconnects(visit.name) : nil
    case .controlling, .watching: nil
    case .locked: needsControl ? ViewerWords.locked(visit.name) : nil
    case .watchOnly: needsControl ? PaletteWords.watchOnly(visit.name) : nil
    case .needsAccessibility: needsControl ? PaletteWords.needsAccessibility(visit.name) : nil
    }
  }

  // A menu item's keys, while Echo's own items show theirs.
  private static func keys(_ chord: MenuChord, _ facts: PaletteFacts) -> String? {
    facts.showsKeys ? chord.shown : nil
  }
}
