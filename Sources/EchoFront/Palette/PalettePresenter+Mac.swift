import EchoModel

extension PalettePresenter {
  // The most rows of the Mac's windows, of its apps and of its commands each: the list isn't lazy, and what the person
  // is after stands among the first or a letter more finds it.
  static let mostOfEach = 8

  /// What the Mac visited names that matches what was typed, each kind best first and at most ``mostOfEach``: its
  /// windows, by their app's name too, its apps, then the menu commands of the app in front there. Only while it is
  /// controlled.
  ///
  /// - Parameters:
  ///   - visit: The visit; nil for none.
  ///   - match: What was typed.
  /// - Returns: The rows with their ranks.
  static func named(
    _ visit: PaletteVisit?,
    matching match: PaletteMatch
  ) -> [(row: PaletteRow, rank: PaletteMatch.Rank)] {
    guard let visit, visit.standing == .controlling else {
      return []
    }
    let named = visit.named
    let windows = match.best(named.windows) { [$0.title, $0.app] }
      .prefix(mostOfEach)
      .map { place, rank in
        let window = named.windows[place]
        let thing = MacThing(kind: .window(display: window.display), ask: named.ask, number: window.id)
        var row = row(thing, window.title, detail: window.app, symbol: PaletteSymbols.window, match)
        row.icon = named.icon(of: window.app)
        return (row, rank)
      }
    let apps = match.best(named.apps) { [$0] }
      .prefix(mostOfEach)
      .map { place, rank in
        let thing = MacThing(kind: .app, ask: named.ask, number: UInt32(place))
        var row = row(thing, named.apps[place], detail: nil, symbol: PaletteSymbols.app, match)
        row.icon = named.icon(of: named.apps[place])
        return (row, rank)
      }
    let commands = match.best(named.commands) { [$0.title] }
      .prefix(mostOfEach)
      .map { place, rank in
        let command = named.commands[place]
        let thing = MacThing(kind: .command, ask: named.ask, number: UInt32(place))
        var row = row(thing, command.title, detail: command.menu, symbol: PaletteSymbols.command, match)
        row.keys = command.keys.isEmpty ? nil : command.keys
        return (row, rank)
      }
    return windows + apps + commands
  }

  /// The first row shown whose icon is still to come from the Mac, which is asked for one at a time.
  ///
  /// - Parameters:
  ///   - sections: What the palette shows.
  ///   - visit: The visit; nil for none.
  /// - Returns: What it names; nil once every row has its icon.
  static func awaitsIcon(_ sections: [PaletteSection], _ visit: PaletteVisit?) -> MacThing? {
    guard let named = visit?.named else {
      return nil
    }
    return sections.lazy.flatMap(\.rows)
      .compactMap { row in if case .mac(let thing) = row.action { thing } else { nil } }
      .first { named.iconWanted(for: $0) != nil }
  }

  private static func row(
    _ thing: MacThing,
    _ title: String,
    detail: String?,
    symbol: String,
    _ match: PaletteMatch
  ) -> PaletteRow {
    PaletteRow(
      action: .mac(thing),
      title: title,
      detail: detail,
      symbol: symbol,
      matched: match.letters(title)
    )
  }
}
