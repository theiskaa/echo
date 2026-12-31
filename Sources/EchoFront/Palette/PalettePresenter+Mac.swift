import EchoModel
import EchoWire

extension PalettePresenter {
  // The most rows of the Mac's windows, of its apps and of its commands each. Not measured: the list isn't lazy, and
  // what the person is after stands among the first or a letter more finds it.
  static let mostOfEach = 8

  /// What stands under the Mac's name before anything is typed: its windows, front to back, then the apps opened lately
  /// that have no window there, at most ``PaletteRecents/most`` of each. The window in front is left out where the
  /// display shown has it, as the person sees it already. Only while the Mac is controlled.
  ///
  /// - Parameter facts: The visit, and the apps opened lately on its Mac.
  /// - Returns: The rows; none for a Mac that names nothing.
  static func lately(_ facts: PaletteFacts) -> [PaletteRow] {
    guard let visit = facts.visit, visit.standing == .controlling else {
      return []
    }
    let named = visit.named
    // A Mac with one display says none is shown.
    let seen = named.windows.prefix(1)
      .filter { $0.display == visit.shownDisplay ?? $0.display }
    let windows = named.windows.dropFirst(seen.count)
      .prefix(PaletteRecents.most)
      .map { windowRow($0, in: named) }
    let shown = Set(named.windows.map(\.app))
    let apps = facts.openedApps.filter { !shown.contains($0) }
      .compactMap(named.apps.firstIndex(of:))
      .prefix(PaletteRecents.most)
      .map { appRow($0, in: named) }
    return windows + apps
  }

  /// What the Mac visited names that matches what was typed, each kind best first and at most ``mostOfEach``: its
  /// windows, by their app's name too, its apps, then the menu commands of the app in front there. A window counts as
  /// opened lately where its app was. Only while it is controlled.
  ///
  /// - Parameters:
  ///   - facts: The visit, and the apps opened lately on its Mac.
  ///   - match: What was typed.
  /// - Returns: The rows with their orders.
  static func named(
    _ facts: PaletteFacts,
    matching match: PaletteMatch
  ) -> [(row: PaletteRow, order: PaletteMatch.Order)] {
    guard let visit = facts.visit, visit.standing == .controlling else {
      return []
    }
    let named = visit.named
    let windows = match.best(named.windows) {
      [$0.title, $0.app]
    } lately: {
      facts.openedApps.firstIndex(of: $0.app)
    }
    .prefix(mostOfEach)
    .map { place, order in (windowRow(named.windows[place], in: named, match), order) }
    let apps = match.best(named.apps) {
      [$0]
    } lately: {
      facts.openedApps.firstIndex(of: $0)
    }
    .prefix(mostOfEach)
    .map { place, order in (appRow(place, in: named, match), order) }
    let commands = match.best(named.commands) {
      [$0.title]
    } lately: {
      named.commandsRun.firstIndex(of: $0)
    }
    .prefix(mostOfEach)
    .map { place, order in
      let command = named.commands[place]
      let thing = MacThing(kind: .command, ask: named.ask, number: UInt32(place))
      var row = row(thing, command.title, detail: command.menu, symbol: PaletteSymbols.command, match)
      row.keys = command.keys.isEmpty ? nil : command.keys
      return (row, order)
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

  private static func windowRow(
    _ window: MacWindow,
    in named: NamedThings,
    _ match: PaletteMatch? = nil
  ) -> PaletteRow {
    let thing = MacThing(kind: .window(display: window.display), ask: named.ask, number: window.id)
    var row = row(thing, window.title, detail: window.app, symbol: PaletteSymbols.window, match)
    row.icon = named.icon(of: window.app)
    return row
  }

  private static func appRow(_ place: Int, in named: NamedThings, _ match: PaletteMatch? = nil) -> PaletteRow {
    let app = named.apps[place]
    let thing = MacThing(kind: .app, ask: named.ask, number: UInt32(place))
    var row = row(thing, app, detail: nil, symbol: PaletteSymbols.app, match)
    row.icon = named.icon(of: app)
    return row
  }

  private static func row(
    _ thing: MacThing,
    _ title: String,
    detail: String?,
    symbol: String,
    _ match: PaletteMatch?
  ) -> PaletteRow {
    PaletteRow(
      action: .mac(thing),
      title: title,
      detail: detail,
      symbol: symbol,
      matched: match?.letters(title)
    )
  }
}
