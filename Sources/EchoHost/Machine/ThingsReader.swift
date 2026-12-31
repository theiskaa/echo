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
  // How long after a window was to be opened it is given up, and how often it is looked at until then. Not measured:
  // less than a viewer waits for its place, and soon enough not to be waited for.
  private static let windowWithin = Duration.seconds(1)
  private static let windowLook = Duration.milliseconds(50)

  private nonisolated let queue = DispatchSerialQueue(label: "dev.theiskaa.echo.things", qos: .userInitiated)
  private nonisolated let hurries = Atomic(0)
  private let notOpened: @Sendable (_ ask: UInt32) -> Void
  private let placed: @Sendable (WindowPlaced) -> Void
  private var ask: UInt32 = 0
  private var windows: [ShownWindow] = []
  private var apps: [URL] = []
  private var front: pid_t = 0
  private var commands: [MenuWalk<AXUIElement>.Found] = []
  // The wait for the window last brought forward, which the next one ends.
  private var waiting: Task<Void, Never>?

  /// Creates a reader that has read nothing.
  ///
  /// - Parameters:
  ///   - notOpened: Told the ask an app or a window was to be opened under when that didn't come.
  ///   - placed: Told where a window that was opened stands then.
  init(
    notOpened: @escaping @Sendable (_ ask: UInt32) -> Void,
    placed: @escaping @Sendable (WindowPlaced) -> Void
  ) {
    self.notOpened = notOpened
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
    var shown: [ShownWindow] = []
    var named: [MacWindow] = []
    for window in ShownWindow.listed() {
      // One whose process isn't among the apps is Echo's, or no app's.
      guard let app = names[window.owner], let (display, region) = window.place(among: places) else {
        continue
      }
      shown.append(window)
      named.append(MacWindow(id: window.number, display: display, place: region, app: app, title: window.title))
    }
    self.ask = ask
    commands = []
    // As many as the answer holds, so only what the viewer was told of opens.
    let things = MacThings(ask: ask, firstOf: named, apps: installed.map(\.name))
    windows = Array(shown.prefix(things.windows.count))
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
  // like it, as one an app draws by itself, the app alone does. The viewer is told where it stands at once, but for one
  // that is slow to come, which is waited for.
  private func bringForward(
    _ window: ShownWindow,
    ask: UInt32,
    on displays: [UInt32],
    while goes: @escaping @Sendable () -> Bool
  ) -> Bool {
    let until = ContinuousClock.now + Self.windowWithin
    let app = FocusSource.answering(AXUIElementCreateApplication(window.owner))
    let found = Self.element(of: window, in: app)
    guard goes() else {
      return false
    }
    waiting?.cancel()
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
    let answered = answer == .success
    if answered, window.isInView(among: places) {
      tell(window, among: places)
    } else {
      wait(for: window, raised: found != nil, inFront: answered, ask: ask, among: places, until: until, while: goes)
    }
    return true
  }

  // Waits for a window that is slow to come: in front, as that of an app that didn't answer in time comes late; and in
  // view, as a window manager parks those of its other workspaces out of it, and brings one back only once focus comes
  // to it. One that never came in front wasn't opened.
  private func wait(
    for window: ShownWindow,
    raised: Bool,
    inFront: Bool,
    ask: UInt32,
    among places: [ShownDisplay],
    until: ContinuousClock.Instant,
    while goes: @escaping @Sendable () -> Bool
  ) {
    // Unstructured: a short wait that runs to its end by itself, unless another window is brought forward first.
    waiting = Task {
      var window = window
      var inFront = inFront
      repeat {
        try? await Task.sleep(for: Self.windowLook)
        guard !Task.isCancelled, goes() else {
          return
        }
        window = shown(window.number) ?? window
        inFront = inFront || window.leads(ShownWindow.listed(), itself: raised)
      } while !(inFront && window.isInView(among: places)) && ContinuousClock.now < until
      if inFront {
        tell(window, among: places)
      } else {
        notOpened(ask)
      }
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
      [ask, notOpened] _, error in
      if error != nil {
        Log.sharing.error("An app the viewer named didn't open")
        notOpened(ask)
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
