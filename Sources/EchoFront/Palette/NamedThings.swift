import CoreGraphics
import EchoModel
import EchoViewer
import EchoWire

/// What the Mac visited can open by name, as it answers: asked afresh each time the palette or the card of its windows
/// opens while the Mac is controlled, and again as control comes back or a session takes the place of one before while
/// one is open. Where its windows have a card, it is asked for them as control comes too, so the card's button shows
/// only for a Mac that names them, the card and the palette open on the windows as last named, and what it named is
/// kept as they close; else it is forgotten. Last Window has it asked anew as a finger lands on its key, so the window
/// that opens is the one behind the front one now. A Mac from before never answers, and names nothing. Pure.
package struct NamedThings: Equatable {
  // Whether its windows have a card here.
  private let listsWindows: Bool
  // What is open, and whether the Mac was asked since it opened, control came and the session began.
  private var use: NamedUse?
  private var isAsked = false
  // Whether the Mac was asked anew for Last Window, and whether its window is then to be opened.
  private var last: LastWindow?
  /// Whether the Mac answered since the visit began, so its windows can have a card: kept while a session takes the
  /// place of one before.
  package private(set) var namesWindows = false
  /// Whether the Mac answered in this session. Only such a Mac is sent what to open: any other would end the session.
  package private(set) var answers = false
  // What was to be opened in this session, by the ask that named it, for the words when it isn't: an app may say so
  // seconds later, once something else was opened too. The palette closes on each, so an ask opens one.
  private var opened: [UInt32: String] = [:]
  /// The newest ask's number, counting on through the visit.
  package private(set) var ask: UInt32 = 0
  /// The ask whose answer named ``windows`` and ``apps``: the newest, or the one before while that is on its way.
  package private(set) var answered: UInt32 = 0

  /// Whether what is here is the Mac's answer to the newest ask, rather than what stood before it.
  package var isAnswered: Bool {
    isAsked && answered == ask
  }

  /// Whether Last Window is to open its window now, as the Mac named them anew.
  package var opensLast: Bool {
    last == .opens && isAnswered
  }

  /// The windows on the Mac's screen, front to back.
  package private(set) var windows: [MacWindow] = []
  /// The Mac's apps, by name.
  package private(set) var apps: [String] = []
  /// The menu commands of the app in front there.
  package private(set) var commands: [MenuCommand] = []
  /// The menu commands run lately on the Mac, latest first: only in this visit, as their names are the Mac's own.
  package private(set) var commandsRun: [MenuCommand] = []

  // The apps' icons as they came, by the app's name, kept through the visit, so one shows at once the next time; nil
  // for an app the Mac has none of.
  private var icons: [String: CGImage?] = [:]

  /// Nothing named and nothing asked, as a visit begins.
  ///
  /// - Parameter listsWindows: Whether the Mac's windows have a card here; not unless said.
  package init(listsWindows: Bool = false) {
    self.listsWindows = listsWindows
  }

  /// The palette or the card opened, or closed. Each opens on the windows as last named, until they come anew, as a
  /// window's number is the Mac's own; an app's and a command's are places in one answer, so those go as the palette
  /// opens. As it closes they stay, for the row run once it is gone.
  ///
  /// - Parameter use: Which is open; nil for neither.
  mutating func want(_ use: NamedUse?) {
    guard use != self.use else {
      return
    }
    self.use = use
    if use != nil {
      last = nil
    }
    switch use {
    case .windows:
      isAsked = false
      commands = []
    case .palette:
      isAsked = false
      apps = []
      commands = []
    case nil where listsWindows:
      break
    case nil:
      askAfresh()
    }
  }

  /// A finger landed on Last Window: the Mac is to name its windows anew, mostly by the lift that opens one.
  mutating func askLast() {
    guard last == nil else {
      return
    }
    last = .asked
    isAsked = false
  }

  /// Last Window was pressed: its window opens once the Mac named them anew (``opensLast``).
  mutating func openLast() {
    askLast()
    last = .opens
  }

  /// The finger slid off Last Window, or its press is over: nothing opens for it any more unless it was pressed.
  mutating func leaveLast() {
    if last == .asked {
      last = nil
    }
  }

  /// The window Last Window opens, which it waits for no more.
  ///
  /// - Returns: The one right behind the front one; nil where the Mac has none.
  mutating func takeLast() -> MacWindow? {
    last = nil
    return windows.dropFirst()
      .first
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
  /// - Returns: What to ask the Mac now; nil when nothing is to be asked.
  mutating func due(controlled: Bool) -> ThingsWanted? {
    guard controlled else {
      askAfresh()
      return nil
    }
    guard use != nil || listsWindows, !isAsked else {
      return nil
    }
    isAsked = true
    ask &+= 1
    return ThingsWanted(ask: ask, commands: use == .palette)
  }

  /// The Mac answered; an answer to an ask before, or that comes once nothing here shows it, names nothing.
  ///
  /// - Parameter heard: What it said.
  /// - Returns: The title of what wasn't opened, to say so; nil for any other answer.
  mutating func heard(_ heard: ThingsHeard) -> String? {
    switch heard {
    case .things(let things):
      answers = true
      namesWindows = true
      if isAsked, things.ask == ask {
        answered = ask
        windows = things.windows
        apps = things.apps
      }
    case .commands(let menus):
      if use == .palette, isAsked, menus.ask == ask {
        commands = menus.list
      }
    case .icon(let ask, let app, let icon):
      if isAsked, ask == answered, apps.indices.contains(Int(app)) {
        icons[apps[Int(app)]] = .some(icon)
      }
    case .picture, .placed:
      break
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
  package func iconWanted(for thing: MacThing) -> AppIconWanted? {
    guard thing.ask == ask, let app = app(of: thing) else {
      return nil
    }
    return iconWanted(ofApp: app)
  }

  /// What to ask the Mac for so the icon of a window's app can show.
  ///
  /// - Parameter id: The window's id.
  /// - Returns: The ask; nil where the icon came or there is none.
  package func iconWanted(ofWindow id: UInt32) -> AppIconWanted? {
    windows.first { $0.id == id }
      .flatMap { iconWanted(ofApp: $0.app) }
  }

  private func iconWanted(ofApp app: String) -> AppIconWanted? {
    guard ask == answered, icons[app] == nil, let place = apps.firstIndex(of: app) else {
      return nil
    }
    return UInt16(exactly: place)
      .map { AppIconWanted(ask: ask, app: $0) }
  }

  /// The app a thing is, or is a window of.
  ///
  /// - Parameter thing: What the Mac named.
  /// - Returns: The app's name; nil for a menu command, and for what the Mac no longer names.
  package func app(of thing: MacThing) -> String? {
    switch thing.kind {
    case .window:
      windows.first { $0.id == thing.number }?.app
    case .app:
      thing.ask == answered && apps.indices.contains(Int(thing.number)) ? apps[Int(thing.number)] : nil
    case .command:
      nil
    }
  }

  /// Something named is to be opened. A menu command is noted as run lately.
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
    if thing.kind == .command, thing.ask == answered, commands.indices.contains(Int(thing.number)) {
      commandsRun = PaletteRecents.noting(onMac: commands[Int(thing.number)], in: commandsRun)
    }
    let what: ThingKind =
      switch thing.kind {
      case .window: .window
      case .app: .app
      case .command: .command
      }
    return OpenThing(ask: thing.ask, what: what, number: thing.number)
  }

  // Where a press of Last Window stands.
  private enum LastWindow {
    case asked
    case opens
  }

  private mutating func askAfresh() {
    isAsked = false
    last = nil
    windows = []
    apps = []
    commands = []
  }
}
