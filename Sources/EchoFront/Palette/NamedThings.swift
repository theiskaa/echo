import CoreGraphics
import EchoModel
import EchoViewer
import EchoWire

/// What the Mac visited can open by name, as it answers the palette: asked afresh each time the palette opens while
/// the Mac is controlled, again as control comes back or a session takes the place of one before while it is open, and
/// forgotten as it closes. A Mac from before never answers, and names nothing. Pure.
package struct NamedThings: Equatable {
  // Whether the palette is open, and whether the Mac was asked since it opened, control came and the session began.
  private var isWanted = false
  private var isAsked = false
  /// Whether the Mac answered in this session. Only such a Mac is sent what to open: any other would end the session.
  package private(set) var answers = false
  // What was to be opened in this session, by the ask that named it, for the words when it isn't: an app may say so
  // seconds later, once something else was opened too. The palette closes on each, so an ask opens one.
  private var opened: [UInt32: String] = [:]
  /// The newest ask's number, counting on through the visit.
  package private(set) var ask: UInt32 = 0
  /// The windows on the Mac's screen, front to back.
  package private(set) var windows: [MacWindow] = []
  /// The Mac's apps, by name.
  package private(set) var apps: [String] = []
  /// The menu commands of the app in front there.
  package private(set) var commands: [MenuCommand] = []

  // The apps' icons as they came, by the app's name, kept through the visit, so one shows at once the next time; nil
  // for an app the Mac has none of.
  private var icons: [String: CGImage?] = [:]

  /// Nothing named and nothing asked.
  package init() {}

  /// The palette opened or closed.
  ///
  /// - Parameter wanted: Whether it is open.
  mutating func want(_ wanted: Bool) {
    isWanted = wanted
    askAfresh()
  }

  /// A session took the place of the one before: what that one named is no longer what the Mac would open.
  mutating func sessionChanged() {
    answers = false
    opened = [:]
    askAfresh()
  }

  /// The visit stands anew.
  ///
  /// - Parameter controlled: Whether the Mac is controlled.
  /// - Returns: The number to ask the Mac under now; nil when nothing is to be asked.
  mutating func due(controlled: Bool) -> UInt32? {
    guard controlled else {
      askAfresh()
      return nil
    }
    guard isWanted, !isAsked else {
      return nil
    }
    isAsked = true
    ask &+= 1
    return ask
  }

  /// The Mac answered; an answer to an ask before, or that comes once the palette closed, names nothing.
  ///
  /// - Parameter heard: What it said.
  /// - Returns: The title of what wasn't opened, to say so; nil for any other answer.
  mutating func heard(_ heard: ThingsHeard) -> String? {
    switch heard {
    case .things(let things):
      answers = true
      if isAsked, things.ask == ask {
        windows = things.windows
        apps = things.apps
      }
    case .commands(let menus):
      if isAsked, menus.ask == ask {
        commands = menus.list
      }
    case .icon(let ask, let app, let icon):
      if isAsked, ask == self.ask, apps.indices.contains(Int(app)) {
        icons[apps[Int(app)]] = .some(icon)
      }
    case .notOpened(let word):
      return opened.removeValue(forKey: word.ask)
    }
    return nil
  }

  /// The icon shown beside what the Mac named: an app's own, or that of the app a window is of.
  ///
  /// - Parameter app: The app's name.
  /// - Returns: The icon; nil until it comes, and where there is none.
  func icon(of app: String) -> CGImage? {
    icons[app] ?? nil
  }

  /// What to ask the Mac for so a thing's icon can show.
  ///
  /// - Parameter thing: What the Mac named.
  /// - Returns: The ask; nil where the icon came or there is none, and for a menu command, which shows none.
  func iconWanted(for thing: MacThing) -> AppIconWanted? {
    let place: Int? =
      switch thing.kind {
      case .app: Int(thing.number)
      case .window:
        windows.first { $0.id == thing.number }
          .flatMap { window in apps.firstIndex(of: window.app) }
      case .command: nil
      }
    guard thing.ask == ask, let place, apps.indices.contains(place), icons[apps[place]] == nil else {
      return nil
    }
    return UInt16(exactly: place)
      .map { AppIconWanted(ask: ask, app: $0) }
  }

  /// Something named is to be opened.
  ///
  /// - Parameters:
  ///   - thing: What.
  ///   - title: What the person saw it called.
  /// - Returns: What to send; nil where the Mac that named it no longer answers.
  mutating func open(_ thing: MacThing, called title: String) -> OpenThing? {
    guard answers else {
      return nil
    }
    opened[thing.ask] = title
    let what: ThingKind =
      switch thing.kind {
      case .window: .window
      case .app: .app
      case .command: .command
      }
    return OpenThing(ask: thing.ask, what: what, number: thing.number)
  }

  private mutating func askAfresh() {
    isAsked = false
    windows = []
    apps = []
    commands = []
  }
}
