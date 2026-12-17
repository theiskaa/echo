import EchoUI
import Foundation

/// The command palette from the open visit and the window: Files, This visit and Echo, each row greyed under its reason
/// while it can't run now, narrowed to what the person typed, best first, the chosen row lit for Return. Pure.
package enum PalettePresenter {
  /// The palette's state.
  ///
  /// - Parameter facts: The visit, the window's items, the keys, what was typed and the row chosen.
  /// - Returns: What it draws: sections with no row matching left out, and the row Return runs, the one chosen while it
  ///   still shows and runs, else the first that runs.
  package static func state(_ facts: PaletteFacts) -> PaletteState {
    let all = [
      PaletteSection(title: PaletteWords.files, rows: files(facts.visit)),
      PaletteSection(title: PaletteWords.visit, rows: visit(facts)),
      PaletteSection(title: PaletteWords.echo, rows: echo(facts)),
    ]
    let sections = narrowed(all, to: facts.query)
    let runs = sections.flatMap(\.rows)
      .filter(\.runs)
      .map(\.action)
    let chosen = facts.chosen.flatMap { runs.contains($0) ? $0 : nil } ?? runs.first
    return PaletteState(
      title: PaletteWords.title,
      prompt: PaletteWords.prompt,
      done: PaletteWords.done,
      clear: PaletteWords.clear,
      query: facts.query,
      sections: sections,
      chosen: chosen,
      empty: sections.isEmpty ? PaletteWords.noMatch(facts.query.trimmingCharacters(in: .whitespacesAndNewlines)) : nil,
      hints: facts.hardwareKeyboard ? PaletteWords.hints : [],
      typing: facts.typing
    )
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

  // With nothing typed, the sections with any row, in order; with something typed, one list with no header of every
  // row that matches, best first (``PaletteMatch``), or none.
  private static func narrowed(_ sections: [PaletteSection], to query: String) -> [PaletteSection] {
    let shown = sections.filter { !$0.rows.isEmpty }
    guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      return shown
    }
    let rows = shown.flatMap(\.rows)
    let order = PaletteMatch.order(rows.map(\.title), query)
    return order.isEmpty ? [] : [PaletteSection(title: nil, rows: order.map { rows[$0] })]
  }

  // Send Files…, Send Photos… and Bring What … Copied: only while controlling, as the pointer they land under and the
  // clipboard they come from are the Mac's.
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
    let watching = visit.standing == .watching
    let held = reason(visit, needsControl: true)
    return [
      PaletteRow(
        action: .sendFiles,
        title: PaletteWords.sendFiles,
        symbol: PaletteSymbols.sendFiles,
        reason: watching ? PaletteWords.takeToSendFiles : held
      ),
      PaletteRow(
        action: .sendPhotos,
        title: PaletteWords.sendPhotos,
        symbol: PaletteSymbols.sendPhotos,
        reason: watching ? PaletteWords.takeToSendPhotos : held
      ),
      PaletteRow(
        action: .bringCopied,
        title: PaletteWords.bring(visit.name),
        symbol: PaletteSymbols.bring,
        reason: watching ? PaletteWords.takeToBring : held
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
    rows += zip(visit.displays.indices, visit.displayIDs)
      .filter { index, _ in index != visit.shownDisplay }
      .map { index, id in
        PaletteRow(
          action: .showDisplay(id),
          title: PaletteWords.show(visit.displays[index]),
          symbol: PaletteSymbols.display,
          reason: picture
        )
      }
    if viewer.scale != .fit || visit.between {
      rows.append(
        PaletteRow(
          action: .fit,
          title: MenuBarWords.fit,
          symbol: PaletteSymbols.fit,
          keys: keys(MenuKeys.fit, facts),
          reason: picture
        )
      )
    }
    if viewer.scale != .actual || visit.between {
      rows.append(
        PaletteRow(
          action: .actualSize,
          title: MenuBarWords.actualSize,
          symbol: PaletteSymbols.actualSize,
          keys: keys(MenuKeys.actualSize, facts),
          reason: picture
        )
      )
    }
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
      rows += windowRows(items)
    }
    rows.append(PaletteRow(action: .disconnect, title: visit.leave, symbol: PaletteSymbols.disconnect))
    return rows
  }

  // Show Keys or Hide Keys, Customize Keys, the keyboard's item and the way to point, as the View menu has them.
  private static func windowRows(_ items: WindowItemsState) -> [PaletteRow] {
    var rows = [PaletteRow(action: .toggleKeys, title: items.keys, symbol: KeyRowSymbols.keyboard)]
    if let keyboard = items.keyboard {
      rows.append(PaletteRow(action: .toggleKeyboard, title: keyboard, symbol: items.keyboardSymbol))
    }
    rows.append(PaletteRow(action: .customizeKeys, title: items.customize, symbol: KeyRowSymbols.customize))
    if let pointing = items.pointing {
      rows.append(PaletteRow(action: .switchPointing, title: pointing.title, symbol: pointing.symbol))
    }
    return rows
  }

  // Gestures, Settings and, with a visit open, the way to another Mac.
  private static func echo(_ facts: PaletteFacts) -> [PaletteRow] {
    var rows = [
      PaletteRow(action: .gestures, title: PaletteWords.gestures, symbol: PaletteSymbols.gestures),
      PaletteRow(
        action: .settings,
        title: MenuBarWords.settings,
        symbol: PaletteSymbols.settings,
        keys: keys(MenuKeys.settings, facts)
      ),
    ]
    if facts.visit != nil {
      rows.append(
        PaletteRow(action: .openAnotherMac, title: PaletteWords.openAnother, symbol: PaletteSymbols.openAnother)
      )
    }
    return rows
  }

  // Why a row can't run where the visit stands: before the Mac let this device in, and, for a row that needs control,
  // while the link is tried again, the Mac is locked or it doesn't let this device control it; nil while it can. The
  // picture's own rows run on a picture a reconnect paused, as its bar's controls do.
  private static func reason(_ visit: PaletteVisit, needsControl: Bool) -> String? {
    switch visit.standing {
    case .opening: PaletteWords.lettingIn(visit.name)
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
