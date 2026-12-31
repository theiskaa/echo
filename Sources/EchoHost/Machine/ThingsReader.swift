import AppKit
import ApplicationServices
import EchoWire
import Synchronization

/// Reads what is on this Mac by name, and opens what the newest answer named. It keeps what that answer's numbers
/// stand for, so a viewer only ever names what it was told of. It runs on a queue of its own, as an app that hangs may
/// take as long as ``FocusSource`` waits to answer each question, which holds none of the threads every task shares.
/// Never Echo: its windows, its menus and other copies of it are neither listed nor opened.
actor ThingsReader {
  // The most a menu is read for. The menus of nine apps, of 81 to 469 commands, took 35 to 634 ms on macOS 27.0, one
  // read of each.
  private static let menuWithin = Duration.seconds(1)
  // How often a window that is slow to come is looked at, and how long after it was to be opened it is given up. Not
  // measured: soon enough not to be waited for, and less than a viewer waits for its place.
  private static let returnLook = Duration.milliseconds(50)
  private static let returnWithin = Duration.seconds(1)

  private nonisolated let queue = DispatchSerialQueue(label: "dev.theiskaa.echo.things", qos: .userInitiated)
  private nonisolated let hurries = Atomic(0)
  private let failed: @Sendable (_ ask: UInt32) -> Void
  private let placed: @Sendable (WindowPlaced) -> Void
  private var ask: UInt32 = 0
  private var windows: [ShownWindow] = []
  private var apps: [URL] = []
  private var front: pid_t = 0
  private var commands: [MenuWalk<AXUIElement>.Found] = []
  // How many windows were brought forward, so only the last is waited for.
  private var brought = 0

  /// Creates a reader that has read nothing.
  ///
  /// - Parameters:
  ///   - failed: Told the ask an app or a window was to be opened under when that didn't come.
  ///   - placed: Told where a window that was opened stands then.
  init(
    failed: @escaping @Sendable (_ ask: UInt32) -> Void,
    placed: @escaping @Sendable (WindowPlaced) -> Void
  ) {
    self.failed = failed
    self.placed = placed
  }

  nonisolated var unownedExecutor: UnownedSerialExecutor {
    // Unsafe: the queue lives as long as this actor, which holds it.
    unsafe queue.asUnownedSerialExecutor()
  }

  /// How many times something was to be opened or asked for, for ``commands(_:front:turn:)`` to stop at the next.
  nonisolated var turn: Int {
    hurries.load(ordering: .relaxed)
  }

  /// Something is to be opened, or asked for anew: a menu being read ends now.
  nonisolated func hurry() {
    hurries.add(1, ordering: .relaxed)
  }

  /// Reads the windows on screen and the apps, in place of what was read for the ask before.
  ///
  /// - Parameters:
  ///   - ask: The viewer's ask.
  ///   - running: The apps open now.
  ///   - displays: This Mac's displays.
  /// - Returns: The windows and the apps.
  func things(_ ask: UInt32, running: [RunningApp], displays: [UInt32]) -> MacThings {
    let began = ContinuousClock.now
    let installed = InstalledApp.all(running: running)
    // An app is called the same beside its window as in its own row, which also tells the viewer whose icon it has.
    let called = Dictionary(installed.map { ($0.url.standardizedFileURL, $0.name) }) { first, _ in first }
    let names = Dictionary(
      running.map { ($0.process, $0.url.flatMap { called[$0.standardizedFileURL] } ?? $0.name) }
    ) { first, _ in first }
    let places = ShownDisplay.all(displays)
    let shown = ShownWindow.listed()
      .compactMap { window in
        // One whose process isn't among the apps is Echo's, or no app's.
        names[window.owner].flatMap { app in
          window.place(among: places)
            .map { place in
              let named = MacWindow(
                id: window.number,
                display: place.display,
                place: place.region,
                app: app,
                title: window.title
              )
              return (window, named)
            }
        }
      }
    self.ask = ask
    commands = []
    // As many as the answer holds, so only what the viewer was told of opens.
    let things = MacThings(ask: ask, firstOf: shown.map(\.1), apps: installed.map(\.name))
    windows = shown.prefix(things.windows.count)
      .map(\.0)
    apps = installed.prefix(things.apps.count)
      .map(\.url)
    Log.sharing.notice(
      "Named \(things.windows.count) windows and \(things.apps.count) apps in \(ContinuousClock.now - began)"
    )
    return things
  }

  /// Reads the menu commands of the app in front, for the ask ``things(_:running:displays:)`` was last read for; as
  /// many as it came to when it took too long, the session ended, or something is to be opened or asked for anew.
  ///
  /// - Parameters:
  ///   - ask: The viewer's ask.
  ///   - front: The app in front; nil while it is Echo.
  ///   - turn: ``turn`` as the read was asked for.
  /// - Returns: The commands; none for another ask than the newest.
  func commands(_ ask: UInt32, front: RunningApp?, turn: Int) -> MenuCommands {
    guard ask == self.ask, let front else {
      return MenuCommands(ask: ask, firstOf: [])
    }
    let began = ContinuousClock.now
    let app = FocusSource.answering(AXUIElementCreateApplication(front.process))
    let walk = MenuWalk(read: Self.read) {
      ContinuousClock.now - began < Self.menuWithin && self.turn == turn && !Task.isCancelled
    }
    let found =
      Self.element(FocusSource.answer(of: app, kAXMenuBarAttribute).1)
      .map { walk.commands(under: $0) } ?? []
    self.front = front.process
    let answer = MenuCommands(ask: ask, firstOf: found.map(\.command))
    commands = Array(found.prefix(answer.list.count))
    Log.sharing.notice("Named \(answer.list.count) menu commands in \(ContinuousClock.now - began)")
    return answer
  }

  /// Draws the icon of an app the newest answer named.
  ///
  /// - Parameter wanted: The ask and the app's place in its answer.
  /// - Returns: The icon; nil for another ask than the newest, or an app it didn't name.
  func icon(_ wanted: AppIconWanted) -> AppIcon? {
    guard wanted.ask == ask, apps.indices.contains(Int(wanted.app)) else {
      return nil
    }
    return AppIcon(answering: wanted, png: InstalledApp.icon(of: apps[Int(wanted.app)]))
  }

  /// A window the newest answer named, as it stands now.
  ///
  /// - Parameter number: Its number.
  /// - Returns: The window; nil for one the answer didn't name, that has gone, or whose app no longer lets it show.
  func shown(_ number: UInt32) -> ShownWindow? {
    windows.first { $0.number == number }
      .flatMap { named in
        ShownWindow.listed()
          .first { $0.number == named.number && $0.owner == named.owner }
      }
  }

  /// Opens what an answer named: a window whichever answer did, as its number is this Mac's own, so one chosen from the
  /// answer before opens while the newest names it too.
  ///
  /// - Parameters:
  ///   - thing: What the viewer named.
  ///   - displays: This Mac's displays, for a window.
  ///   - goes: Whether it still goes, asked just before anything here changes.
  /// - Returns: Whether it opened, an app as far as macOS was told to.
  func open(_ thing: OpenThing, on displays: [UInt32], while goes: @escaping @Sendable () -> Bool) -> Bool {
    guard thing.what == .window || thing.ask == ask else {
      return false
    }
    switch thing.what {
    case .window:
      return shown(thing.number)
        .map { bringForward($0, ask: thing.ask, on: displays, while: goes) } ?? false
    case .app:
      return apps.indices.contains(Int(thing.number)) && launch(apps[Int(thing.number)], while: goes)
    case .command:
      return commands.indices.contains(Int(thing.number)) && press(commands[Int(thing.number)], while: goes)
    }
  }

  // The window comes to the front of its app, and its app to the front of the Mac; where Accessibility names no window
  // like it, as one an app draws by itself, the app alone does. One parked out of view, as a window manager keeps those
  // of its other workspaces, is brought back by that as focus comes to it, and stands where it will only then.
  private func bringForward(
    _ window: ShownWindow,
    ask: UInt32,
    on displays: [UInt32],
    while goes: @escaping @Sendable () -> Bool
  ) -> Bool {
    let until = ContinuousClock.now + Self.returnWithin
    let app = FocusSource.answering(AXUIElementCreateApplication(window.owner))
    let found = Self.element(of: window, in: app)
    guard goes() else {
      return false
    }
    brought += 1
    if let found {
      // Its app's main window too, or focus may stay in the one that had it.
      AXUIElementSetAttributeValue(found, kAXMainAttribute as CFString, kCFBooleanTrue)
      AXUIElementPerformAction(found, kAXRaiseAction as CFString)
    }
    let answer = AXUIElementSetAttributeValue(app, kAXFrontmostAttribute as CFString, kCFBooleanTrue)
    guard Self.went(answer) else {
      return false
    }
    let places = ShownDisplay.all(displays)
    if answer == .success, window.isInView(among: places) {
      tell(window, among: places)
    } else {
      waits(for: window, ask: ask, until: until, among: places, while: goes) {
        answer == .success || window.leads(ShownWindow.listed(), itself: found != nil)
      }
    }
    return true
  }

  // A window parked out of view is waited for until it is back in it, and one whose app didn't answer in time until it
  // is in front, as a slow app's comes late; the viewer is told where it stands then, or that it didn't open where the
  // app hangs.
  private func waits(
    for window: ShownWindow,
    ask: UInt32,
    until: ContinuousClock.Instant,
    among places: [ShownDisplay],
    while goes: @escaping @Sendable () -> Bool,
    came: @escaping () -> Bool
  ) {
    let turn = brought
    // Unstructured: a short wait that runs to its end by itself, and does nothing once another window was opened.
    Task {
      var stands = window
      var hasCome = false
      repeat {
        try? await Task.sleep(for: Self.returnLook)
        guard turn == brought, goes() else {
          return
        }
        stands = shown(window.number) ?? stands
        hasCome = hasCome || came()
      } while (!hasCome || !stands.isInView(among: places)) && ContinuousClock.now < until
      guard hasCome else {
        failed(ask)
        return
      }
      tell(stands, among: places)
    }
  }

  // Never the sliver of one still parked, which the viewer would take for the window.
  private func tell(_ window: ShownWindow, among places: [ShownDisplay]) {
    if window.isInView(among: places), let place = window.place(among: places) {
      placed(WindowPlaced(window: window.number, display: place.display, place: place.region))
    }
  }

  // Told and not waited for, as an app may take seconds to open; one macOS refuses is said once it says so.
  private func launch(_ app: URL, while goes: () -> Bool) -> Bool {
    guard !RunningApp.isEcho(app), goes() else {
      return false
    }
    NSWorkspace.shared.openApplication(at: app, configuration: NSWorkspace.OpenConfiguration()) {
      [ask, failed] _, error in
      if error != nil {
        Log.sharing.error("An app the viewer named didn't open")
        failed(ask)
      }
    }
    return true
  }

  // Pressed only while its app is still in front and it still is what was named, and on.
  private func press(_ command: MenuWalk<AXUIElement>.Found, while goes: () -> Bool) -> Bool {
    let app = FocusSource.answering(AXUIElementCreateApplication(front))
    guard FocusSource.answer(of: app, kAXFrontmostAttribute).1 as? Bool == true,
      let now = Self.read(command.item), now.isOn, now.title == command.title, goes()
    else {
      return false
    }
    return Self.went(AXUIElementPerformAction(command.item, kAXPressAction as CFString))
  }

  // No answer in time counts as done: a command that opens a dialog answers only once the dialog closes, so it is
  // neither pressed again nor said not to have gone.
  private static func went(_ answer: AXError) -> Bool {
    answer == .success || answer == .cannotComplete
  }
}
