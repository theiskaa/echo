import AppKit
import Carbon.HIToolbox
import CoreGraphics
import EchoLink
import EchoWire
import Synchronization

/// Posts the viewer's input on this Mac, in order, from its own task: to the session event tap only, and nothing while
/// the screen is locked but a password for this account's own lock screen, from a viewer the person here let unlock it
/// (``unlocks(_:)``), typed there through the HID event tap. The session decides whether this viewer may control the
/// Mac. What it posts is tagged, and the
/// app drops tagged events that reach Echo's own windows. A system action is carried out in its turn, by opening its
/// app or posting its shortcut, and one that can't be is refused rather than typed into the app in front. Text the
/// viewer pasted goes on the clipboard with its ⌘V, and files or a picture it pasted go on the clipboard and are pasted
/// with ⌘V, each in its turn as one step. Anything
/// that waited behind something slow, as a drop, goes only if no release, lock or end came meanwhile, and a held key's
/// repeat only if nothing newer of its key did (``WaitingRepeats``); repeats go no faster than this Mac's own
/// (``RepeatSpacing``).
actor InputPoster {
  private enum Order {
    case post(InputMessage, ticket: WaitingRepeats.Ticket?)
    case hold(Modifiers)
    case unlock(UnlockText, ticket: WaitingRepeats.Ticket?, opening: Int)
    case pace(KeyRepeatPace)
    case show(UInt32, place: UInt32)
    case layout(LayoutTable)
    case lock(Bool)
    case letGo
    case drop([URL], CGPoint, WaitingRepeats.Ticket, CheckedContinuation<Bool, Never>)
    case paste(@Sendable () -> ClipboardFiles?, @Sendable () -> Bool, CheckedContinuation<FileFailure?, Never>)
    case point(UInt16, UInt16, CheckedContinuation<CGPoint?, Never>)
    case settle(CheckedContinuation<Void, Never>)

    // Whether it holds up what is behind it: it may take a while, and it goes only while no let go waits, so what was
    // typed after it goes no more than it does.
    var holdsUp: Bool {
      switch self {
      case .post(.paste, _), .post(.systemAction, _), .post(.open, _), .drop, .paste: true
      default: false
      }
    }
  }

  private let source: CGEventSource
  private let clipboard: Clipboard
  private let dropping: @Sendable ([URL], CGPoint, _ goes: @escaping @Sendable () -> Bool) async -> DropOutcome
  private let opening: SystemOpening
  private let shortcuts: ShortcutList
  private let refused: @Sendable (SystemAction) -> Void
  private let thingsHere: ThingsHere
  private let notOpened: @Sendable (UInt32) -> Void
  private let queue: AsyncStream<Order>
  private let orders: AsyncStream<Order>.Continuation
  private let waiting = Mutex(WaitingRepeats())
  private let send: @Sendable (CGEvent) -> Void
  private let sendAtLockScreen: @Sendable (CGEvent) -> Void
  private let atLockScreen: @Sendable () -> Bool
  // Whether the session lets this viewer unlock this Mac now, set at once, ahead of anything queued, so a password
  // still in the queue as it closes is never typed; and how many times it has been let since this poster began, so a
  // password counts only under the leave it came under.
  private let door = Mutex((open: false, openings: 0))
  private let elapsed: @Sendable () -> Duration
  private let bounds: @Sendable (UInt32) -> CGRect
  private let dragCount: @Sendable () async -> Int
  private let exited: @Sendable (HeldPress?) -> Void
  private let button: @Sendable () -> (session: Bool, hardware: Bool)
  private var spacing = RepeatSpacing()
  private var state = InputState()
  private var display: UInt32 = 0
  private var place: UInt32 = 0
  private var table = LayoutTable()
  private var locked = false
  private var at: CGPoint?
  // Where the viewer last put the pointer on the display shown, across and down it, so a scroll lands there on the
  // display as it is now, wherever it has moved since.
  private var aim: (x: UInt16, y: UInt16)?
  private var remainder: (x: Double, y: Double) = (0, 0)
  private var scrolls = ScrollSequences()
  #if DEBUG
    private var scrollTimes = ScrollTimes()
  #endif
  // How many primary presses were taken off the queue, and the one posted and still held, with its place in the queue.
  private var presses = 0
  private let pressing = Mutex<(press: HeldPress, ticket: WaitingRepeats.Ticket)?>(nil)

  /// Creates the poster; fails when macOS gives no event source.
  ///
  /// - Parameters:
  ///   - clipboard: Where text the viewer copied goes, with the ⌘V that pastes it.
  ///   - opening: Opens the app a system action is.
  ///   - shortcuts: macOS's own shortcuts, which a system action's is judged against.
  ///   - refused: Told each system action that couldn't be carried out, as it is refused.
  ///   - here: Opens what the viewer names, in turn with its input.
  ///   - notOpened: Told the ask of each thing named that wasn't opened.
  ///   - dropping: Drops files at a point, as a person's drag would, only while it still goes as its press is posted;
  ///     whether it moved the pointer there, and whether the place there took them.
  ///   - clock: What repeats are spaced on.
  ///   - bounds: Where a display is now, in global points; empty for one that isn't there.
  ///   - dragCount: The drag pasteboard's change count now, read just before each primary press is posted, and before
  ///     the first move that drags it.
  ///   - exited: Told, in turn with the input before it, each time the viewer carried its pointer out of the picture:
  ///     the press posted and still held then; nil when none is.
  ///   - button: Whether the primary button is down now: in the session, as everything posted there left it, and on
  ///     this Mac's own mouse.
  ///   - send: Posts one event: to the session event tap.
  ///   - sendAtLockScreen: Posts one event of a password at the lock screen: to the HID event tap, as the lock screen
  ///     takes nothing posted to the session's, measured on macOS 27.0.1.
  ///   - atLockScreen: Whether this account's own lock screen is in front, read now.
  init?(
    clipboard: Clipboard,
    opening: SystemOpening,
    shortcuts: ShortcutList,
    refused: @escaping @Sendable (SystemAction) -> Void,
    here: ThingsHere = .none,
    notOpened: @escaping @Sendable (UInt32) -> Void = { _ in },
    dropping: @escaping @Sendable ([URL], CGPoint, _ goes: @escaping @Sendable () -> Bool) async -> DropOutcome,
    clock: any Clock<Duration> = ContinuousClock(),
    bounds: @escaping @Sendable (UInt32) -> CGRect = { CGDisplayBounds($0) },
    dragCount: @escaping @Sendable () async -> Int = { 0 },
    exited: @escaping @Sendable (HeldPress?) -> Void = { _ in },
    button: @escaping @Sendable () -> (session: Bool, hardware: Bool) = { (true, false) },
    send: @escaping @Sendable (CGEvent) -> Void = { $0.post(tap: .cgSessionEventTap) },
    sendAtLockScreen: @escaping @Sendable (CGEvent) -> Void = { $0.post(tap: .cghidEventTap) },
    atLockScreen: @escaping @Sendable () -> Bool = { ScreenLock.reading(LockWatch.now) == .locked }
  ) {
    // A source of its own, so this Mac's own keyboard state never mixes into what the viewer sends.
    guard let source = CGEventSource(stateID: .privateState) else {
      return nil
    }
    self.source = source
    self.clipboard = clipboard
    self.opening = opening
    self.shortcuts = shortcuts
    self.refused = refused
    thingsHere = here
    self.notOpened = notOpened
    self.dropping = dropping
    elapsed = clock.elapsed()
    self.bounds = bounds
    self.dragCount = dragCount
    self.exited = exited
    self.button = button
    self.send = send
    self.sendAtLockScreen = sendAtLockScreen
    self.atLockScreen = atLockScreen
    (queue, orders) = AsyncStream<Order>.makeStream()
  }

  /// Posts what is sent, in order, until ``finish()``; the lane reader never waits on it.
  func work() async {
    for await order in queue {
      await run(order)
      if order.holdsUp {
        waiting.withLock { $0.heldUp() }
      }
    }
  }

  /// Whether Echo may post input on this Mac.
  nonisolated var mayControl: Bool {
    AXIsProcessTrusted()
  }

  /// The viewer's primary press posted here and still held, numbered by every primary press taken off the queue, from
  /// 1, with the drag pasteboard's count as it went down; nil when none is: one refused, let go of, or released here as
  /// the display shown changed, the screen locked or everything was let go. Nil for good from the moment a let go, a
  /// lock or the end is queued after it, before its release has its turn, and once the button isn't as Echo left it:
  /// up in the session, or down on this Mac's own mouse, as someone here pressed it too.
  nonisolated var pressed: HeldPress? {
    pressing.withLock { held in
      if let ticket = held?.ticket {
        let button = button()
        if !goes(ticket) || !button.session || button.hardware {
          held = nil
        }
      }
      return held?.press
    }
  }

  /// Posts one message, after those before it.
  ///
  /// - Parameter message: The message.
  /// - Returns: Whether the screen was locked, and how many times it had locked, as the message was queued.
  @discardableResult
  nonisolated func post(_ message: InputMessage) -> (locked: Bool, locks: Int) {
    // Noted and queued as one, so the numbers follow the queue's order, and the lock read is the one it went under. A
    // password that came while the door was shut is never kept, so no later leave types it.
    waiting.withLock { waiting in
      if case .unlock(let password) = message {
        if let opening = door.withLock({ $0.open ? $0.openings : nil }) {
          _ = orders.yield(.unlock(password, ticket: waiting.queue(message), opening: opening))
        }
      } else {
        _ = orders.yield(.post(message, ticket: waiting.queue(message)))
      }
      return (waiting.locked, waiting.locks)
    }
  }

  /// Holds modifiers after the messages before, with none of their keys pressed: what is posted next goes with them,
  /// until a key or a let go says otherwise.
  ///
  /// - Parameter modifiers: The modifiers.
  nonisolated func hold(_ modifiers: Modifiers) {
    orders.yield(.hold(modifiers))
  }

  /// The picture now shows `display`, which positions are fractions of, at `place`: a move, a click or a scroll aimed
  /// at another place, taken off the queue after this, goes nowhere.
  ///
  /// - Parameters:
  ///   - display: The display shown.
  ///   - place: Its place, as the picture's start says.
  nonisolated func show(_ display: UInt32, place: UInt32 = 0) {
    orders.yield(.show(display, place: place))
  }

  /// This Mac's keyboard layout is now `table`, which one character typed with a modifier held is looked up in.
  nonisolated func layout(_ table: LayoutTable) {
    orders.yield(.layout(table))
  }

  /// The screen locked or unlocked; locking lets go of everything, and nothing is posted until it unlocks but a
  /// password typed at the lock screen, while ``unlocks(_:)`` lets it.
  nonisolated func lock(_ locked: Bool) {
    waiting.withLock { waiting in
      waiting.lock(locked)
      _ = orders.yield(.lock(locked))
    }
  }

  /// Whether the session lets this viewer unlock this Mac now: the person here allowed it, it may control this Mac, and
  /// this account's own lock screen is in front. Takes effect at once, ahead of anything queued.
  nonisolated func unlocks(_ open: Bool) {
    door.withLock { door in
      if open, !door.open {
        door.openings += 1
      }
      door.open = open
    }
  }

  /// Whether the screen is locked, and how many times it has locked, as this poster was told: at once, ahead of
  /// anything waiting in its queue.
  nonisolated var lockState: (locked: Bool, locks: Int) {
    waiting.withLock { ($0.locked, $0.locks) }
  }

  /// How a held key repeats here, as just read: repeats go no faster from now.
  nonisolated func pace(_ pace: KeyRepeatPace) {
    orders.yield(.pace(pace))
  }

  /// Drops files where the viewer let them go, after the input before it; the input after it waits for it, as it waits
  /// behind a paste (``paste(_:while:)``). Nothing is dropped while the screen is locked, while the viewer holds a
  /// button down, or off the display shown.
  ///
  /// - Parameters:
  ///   - files: The files, on this Mac.
  ///   - point: The place checked for the drop, in global points, as ``point(x:y:)`` gave it.
  /// - Returns: Whether the place there took them.
  nonisolated func drop(_ files: [URL], at point: CGPoint) async -> Bool {
    await withCheckedContinuation { taken in
      let ticket = waiting.withLock { $0.queueOther() }
      if case .terminated = orders.yield(.drop(files, point, ticket, taken)) {
        taken.resume(returning: false)
      }
    }
  }

  /// Puts what the viewer pasted on the clipboard and pastes it with ⌘V, in turn after the input before it, as one
  /// step nothing can come between: only while the screen is unlocked and it still goes, asked before it is made and
  /// again as it is written. The ⌘V goes as a keyboard types it, outside what the viewer holds, on this Mac's layout.
  ///
  /// - Parameters:
  ///   - pasted: Makes what goes on the clipboard, once it goes; nil when what came can't go there.
  ///   - goes: Whether it still goes.
  /// - Returns: Nil once pasted, else why not, as ``Posting/paste`` says.
  nonisolated func paste(
    _ pasted: @escaping @Sendable () -> ClipboardFiles?,
    while goes: @escaping @Sendable () -> Bool
  ) async -> FileFailure? {
    await withCheckedContinuation { done in
      if case .terminated = orders.yield(.paste(pasted, goes, done)) {
        done.resume(returning: .cancelled)
      }
    }
  }

  /// Where a point the viewer sent is on this Mac's screen: on the display shown once everything queued before it was
  /// posted, so a display shown since it was sent, or before it, counts in the order it came, in global points.
  ///
  /// - Parameters:
  ///   - x: Across the display, as a pointer's.
  ///   - y: Down the display, as a pointer's.
  /// - Returns: The point; nil when no display is shown, or the queue ended first.
  nonisolated func point(x: UInt16, y: UInt16) async -> CGPoint? {
    await withCheckedContinuation { found in
      if case .terminated = orders.yield(.point(x, y, found)) {
        found.resume(returning: nil)
      }
    }
  }

  /// Waits until everything queued before now went, or the queue ended.
  nonisolated func settled() async {
    await withCheckedContinuation { gone in
      if case .terminated = orders.yield(.settle(gone)) {
        gone.resume()
      }
    }
  }

  /// Everything waiting in the queue is dropped at once, as the session ends: nothing queued before now is posted,
  /// even while something slow ahead of it, as a drop, still holds the queue.
  nonisolated func cut() {
    waiting.withLock { $0.cut() }
  }

  /// Lets go of everything held, then ends ``work()``.
  nonisolated func finish() {
    waiting.withLock { waiting in
      waiting.cut()
      _ = orders.yield(.letGo)
    }
    orders.finish()
  }

  private func run(_ order: Order) async {
    switch order {
    case .unlock(let password, let ticket, let opening):
      if let ticket {
        typeAtLockScreen(password.typed.text, ticket: ticket, opening: opening)
      }
    // Before the lock is asked, as one a lock overtook is said not to have opened.
    case .post(.open(let thing), let ticket):
      let goes = stillGoes(ticket)
      guard goes(), await thingsHere.open(thing, goes) else {
        notOpened(thing.ask)
        return
      }
    case .post(let message, let ticket):
      let press = Self.primaryDown(message)
      // A new press ends what the last one held could begin, even when it is refused: its button still comes up.
      if press {
        presses += 1
        pressing.withLock { $0 = nil }
      }
      guard !locked else {
        return
      }
      // Aimed at a place shown before, it would land on another display; a release still goes, so nothing stays down.
      if let aimed = message.place, aimed != place, !message.releases {
        return
      }
      if let ticket, !goes(message, ticket) {
        return
      }
      switch message {
      case .clipboard(let text):
        await clipboard.write(text, while: stillGoes(ticket))
      case .paste(let paste):
        await post(paste, while: stillGoes(ticket))
      case .systemAction(let request):
        await carryOut(request.action, ticket)
      case .draggedOut:
        // In turn: the press and the moves before it went, or didn't, by now.
        exited(pressed)
      default:
        guard press || dragsFirst(message) else {
          deliver(message)
          return
        }
        // Read just before the press goes, and again before its first drag move, after everything before each, so a
        // drag that came and went meanwhile is never taken for one begun under it; asked again after the read.
        let count = await dragCount()
        if let ticket, waiting.withLock({ $0.isStale(ticket) }) {
          return
        }
        deliver(message, counted: count, ticket: ticket)
      }
    case .hold(let modifiers):
      if !locked {
        state.hold(modifiers)
      }
    case .pace(let pace):
      spacing.pace = pace
    case .show(let display, let place):
      // Another display: a button held and what scrolled on the one before end there, and nothing is posted at its
      // last point again.
      if display != self.display {
        releaseButtons()
        closeScrolls()
        at = nil
        aim = nil
      }
      self.display = display
      self.place = place
    case .layout(let table):
      self.table = table
    case .lock(let locked):
      self.locked = locked
      if locked {
        release()
      }
    case .letGo:
      release()
    case .paste(let pasted, let goes, let done):
      done.resume(returning: await pasteInTurn(pasted, while: goes))
    case .point(let x, let y, let found):
      found.resume(returning: PointerMap.point(x: x, y: y, on: bounds(display)))
    case .settle(let gone):
      gone.resume()
    case .drop(let files, let point, let ticket, let taken):
      // The very place that was checked, and only while it is still on the display shown: a switch since would put
      // the drop somewhere nobody looked. A let go, the end of the session or a lock since it was queued cuts it, as
      // it cuts what else waits, and asked again as its press goes, after the drop's own waits.
      let shown = bounds(display)
      let goes: @Sendable () -> Bool = { [weak self] in self?.goes(ticket) ?? false }
      guard goes(), !locked, state.held.buttons.isEmpty, shown.contains(point) else {
        taken.resume(returning: false)
        return
      }
      let outcome = await dropping(files, point, goes)
      // A drop that posted its press left the pointer there; the viewer's next move takes it back.
      if outcome != .notPosted {
        at = point
        aim = PointerMap.position(of: point, on: shown)
      }
      taken.resume(returning: outcome == .taken)
    }
  }

  // A paste's turn: written, then pasted, while it still goes.
  private func pasteInTurn(
    _ pasted: @Sendable () -> ClipboardFiles?,
    while goes: @escaping @Sendable () -> Bool
  ) async -> FileFailure? {
    guard !locked, goes() else {
      return .cancelled
    }
    // The ⌘V is made whole first: one missing a key would leave V down there, or paste nothing.
    let code = table.key(for: "v", held: .command)?.code ?? UInt16(kVK_ANSI_V)
    let keys = SystemShortcut(code: code, modifiers: .command)
      .keys(holding: state.modifiers)
    let events = keys.compactMap { InputEvents.key($0, repeating: false, source: source) }
    guard events.count == keys.count else {
      return .couldntWrite
    }
    guard let files = pasted() else {
      return .couldntWrite
    }
    guard await clipboard.write(files, while: { goes() }) else {
      return goes() ? .couldntWrite : .cancelled
    }
    // Asked a last time after the write's wait, with nothing to wait for between this and the ⌘V going: a let go, a
    // lock or a stop that came meanwhile leaves the copy on the clipboard, never pasted.
    guard !waiting.withLock({ $0.locked }), goes() else {
      return .cancelled
    }
    for event in events {
      send(event)
    }
    return nil
  }

  // Apps is opened; a shortcut macOS's list can judge goes only when it is on there, read afresh, and the others go
  // unchecked. The shortcut goes as a keyboard types it, its modifiers' own keys around it, outside what the viewer
  // holds, which the session is left with.
  // A shortcut read for while a release came goes no more.
  private func carryOut(_ action: SystemAction, _ ticket: WaitingRepeats.Ticket?) async {
    switch SystemActions.route(action) {
    case .open(let app):
      guard await opening.open(app) else {
        refused(action)
        return
      }
    case .post(let shortcut, let judged):
      if judged {
        guard let listed = await shortcuts.read(), shortcut.isOn(in: listed) else {
          refused(action)
          return
        }
      }
      if let ticket, locked || waiting.withLock({ $0.isOver(ticket) }) {
        return
      }
      if SystemActions.followsPointer(action) {
        pointerOntoShown()
      }
      for event in InputEvents.shortcut(shortcut, holding: state.modifiers, source: source) {
        send(event)
      }
    }
  }

  // Whether something queued with this ticket still goes: no let go or cut was queued since, and the screen isn't
  // locked.
  private nonisolated func goes(_ ticket: WaitingRepeats.Ticket) -> Bool {
    waiting.withLock { !$0.locked && !$0.isOver(ticket) }
  }

  // Whether what was queued with `ticket` still goes, asked as it is written; always for what has none.
  private func stillGoes(_ ticket: WaitingRepeats.Ticket?) -> @Sendable () -> Bool {
    { [weak self] in ticket.map { self?.goes($0) ?? false } ?? true }
  }

  // Pasted text goes on the clipboard and its ⌘V goes in this same turn, so nothing queued after it, as a paste of
  // files, takes the clipboard first. The ⌘V is made first, and goes only once the text is written while it still
  // goes; a press of its own, so a V still held here comes up before it.
  private func post(_ paste: PastedText, while goes: @escaping @Sendable () -> Bool) async {
    guard let down = InputEvents.key(paste.key, repeating: false, source: source) else {
      Log.sharing.error("A paste's ⌘V couldn't be made, so nothing was pasted")
      return
    }
    guard await clipboard.write(paste.text, while: goes), goes() else {
      if goes() {
        Log.sharing.error("A paste's text couldn't go on the clipboard, so nothing was pasted")
      }
      return
    }
    let code = paste.key.code
    if state.keys.contains(code), let up = Key(code: code, down: false, modifiers: paste.key.modifiers) {
      deliver(.key(up))
    }
    state.note(.key(paste.key))
    send(down)
  }

  // Whether a message goes at its turn: none that something queued after it made stale, and a key's repeat only no
  // sooner than this Mac's own interval after the last; the first down of a key starts the count, and its up ends it.
  private func goes(_ message: InputMessage, _ ticket: WaitingRepeats.Ticket) -> Bool {
    guard case .key(let key) = message.postedAs else {
      return !waiting.withLock { $0.isStale(ticket) }
    }
    guard !waiting.withLock({ $0.isStale(ticket, of: key.code) }) else {
      return false
    }
    guard !ticket.isRepeat else {
      return spacing.allows(key.code, at: elapsed())
    }
    if key.down {
      spacing.down(key.code, at: elapsed())
    } else {
      spacing.up(key.code)
    }
    return true
  }

  // Types a password at this account's own lock screen, then Return, in this one turn: each press only while the door
  // stands, the session that sent it still takes input, and the lock screen is still in front as read just before it,
  // so none of it reaches a Mac unlocked meanwhile, by the person here or by the characters before it, nor goes on
  // once the viewer left. Each character's events are made only as it comes, so a password refused costs nothing.
  // What a character pressed always comes up, and only that, so no ⇧ stays down. A try cut off takes back what it
  // typed, while the lock screen is still in front, so the next is not typed after it.
  private func typeAtLockScreen(_ password: String, ticket: WaitingRepeats.Ticket, opening: Int) {
    let mayGo = { [self] in
      let open = door.withLock { $0.open && $0.openings == opening }
      let stale = waiting.withLock { $0.isOver(ticket) }
      return open && !stale && atLockScreen()
    }
    var typed = 0
    for character in password {
      guard mayGo(), press(InputEvents.atLockScreen(character, table: table, source: source), while: mayGo) else {
        takeBack(typed)
        return
      }
      typed += 1
    }
    if !press(InputEvents.stroke(kVK_Return, source: source), while: mayGo) {
      takeBack(typed)
    }
  }

  // Presses each of a stroke's keys while `mayGo` holds just before it, then lets go of what it pressed, its releases
  // being its presses' in reverse. Whether every key went; a stroke that couldn't be made went nowhere.
  private func press(_ stroke: (presses: [CGEvent], releases: [CGEvent]), while mayGo: () -> Bool) -> Bool {
    guard !stroke.presses.isEmpty else {
      return false
    }
    for (index, press) in stroke.presses.enumerated() {
      guard mayGo() else {
        for release in stroke.releases.suffix(index) {
          sendAtLockScreen(release)
        }
        return false
      }
      sendAtLockScreen(press)
    }
    stroke.releases.forEach(sendAtLockScreen)
    return true
  }

  // Deletes the characters a try cut off had typed, one by one while the lock screen is still in front.
  private func takeBack(_ typed: Int) {
    let delete = InputEvents.stroke(kVK_Delete, source: source)
    for _ in 0..<typed {
      guard press(delete, while: atLockScreen) else {
        return
      }
    }
  }

  // The pointer goes onto the display shown, where the viewer left it or to its middle, when it is on another.
  private func pointerOntoShown() {
    let shown = bounds(display)
    // Where the viewer put it on the display as it is now, else where it last went.
    guard let now = CGEvent(source: nil)?.location,
      let point = PointerMap.onto(shown, from: now, last: here ?? at)
    else {
      return
    }
    at = point
    if aim == nil {
      aim = PointerMap.position(of: point, on: shown)
    }
    if let event = InputEvents.move(to: point, buttons: [], modifiers: state.modifiers, source: source) {
      send(event)
    }
  }

  // Whether a message is the first move dragging the viewer's primary press held here.
  private func dragsFirst(_ message: InputMessage) -> Bool {
    guard case .pointer(let pointer) = message, pointer.buttons.contains(.left) else {
      return false
    }
    return pressing.withLock { $0.map { !$0.press.dragged } ?? false }
  }

  // Whether a message is the primary button going down.
  private static func primaryDown(_ message: InputMessage) -> Bool {
    guard case .click(let click) = message else {
      return false
    }
    return click.button == Click.primary && click.down
  }

  // Posts a message; a primary press, and its first drag move, with the drag pasteboard's count read just before it,
  // and its place in the queue.
  private func deliver(_ message: InputMessage, counted: Int? = nil, ticket: WaitingRepeats.Ticket? = nil) {
    let bounds = bounds(display)
    let event: CGEvent?
    switch message {
    case .key(let key):
      let repeating = state.note(message)
      event = InputEvents.key(key, repeating: repeating, source: source)
    case .pointer(let pointer):
      // Kept even while the display is away, so a scroll once it is back lands where the viewer put the pointer.
      aim = (pointer.x, pointer.y)
      // A display that went keeps the last point it had, where a held button still comes up.
      guard let point = PointerMap.point(x: pointer.x, y: pointer.y, on: bounds) else {
        return
      }
      at = point
      // Only a button whose press went here drags, so a move never drags with one this Mac never saw go down.
      let buttons = state.posted(pointer.buttons)
      event = InputEvents.move(
        to: point,
        buttons: buttons,
        other: state.otherButton,
        modifiers: state.modifiers,
        source: source
      )
      if let counted, event != nil, buttons.contains(.left) {
        dragged(counted)
      }
    case .click(let click):
      // A release whose display went comes up at the last point there, so no button stays down; one of a button not
      // held, which came up already, goes nowhere.
      guard click.down || state.held.buttons.contains(click.button) else {
        return
      }
      let mapped = PointerMap.point(x: click.x, y: click.y, on: bounds)
      guard let point = mapped ?? (click.down ? nil : lastPoint) else {
        return
      }
      at = point
      // A release at the place shown is where the viewer's pointer is now, even when it comes up at the last point.
      if mapped != nil || message.place == place {
        aim = (click.x, click.y)
      }
      state.note(message)
      event = InputEvents.click(click, at: point, modifiers: state.modifiers, source: source)
      if click.button == Click.primary {
        var held: (press: HeldPress, ticket: WaitingRepeats.Ticket)?
        if click.down, event != nil, let counted, let ticket {
          held = (HeldPress(number: presses, count: counted), ticket)
        }
        pressing.withLock { $0 = held }
      }
    case .scroll(let scroll):
      guard scrolls.admits(scroll) else {
        return
      }
      // Where the viewer's pointer is on the display shown as it is now: with that display gone, nothing moves, and
      // what was open closes.
      guard let point = here else {
        closeScrolls()
        return
      }
      at = point
      // A new sequence keeps nothing of what the last left short of a whole point.
      if scroll.phase == .began || scroll.phase == .mayBegin {
        remainder = (0, 0)
      }
      event = InputEvents.scroll(scroll, at: point, modifiers: state.modifiers, remainder: &remainder, source: source)
      if event != nil {
        posted(scroll)
      }
    case .text(let text):
      // The key it may become goes down and up at once, so nothing of it is noted as held.
      for event in InputEvents.typed(text.text, held: state.modifiers, table: table, source: source) {
        send(event)
      }
      return
    case .letGo:
      release()
      return
    case .frameAck, .clipboard, .paste, .draggedOut, .systemAction, .unlock, .open:
      return
    }
    if let event {
      send(event)
    }
  }

  // The press held was dragged by a move posted now: only while the drag pasteboard's count is still as it went down,
  // read just before, as a drag that began before its press moved was never begun by it.
  private func dragged(_ counted: Int) {
    pressing.withLock { held in
      guard held?.press.dragged == false else {
        return
      }
      if held?.press.count == counted {
        held?.press.dragged = true
      } else {
        held = nil
      }
    }
  }

  // A scroll was posted: what is open changes, and a debug build logs what its sequences of scrolls did, so a trial's
  // can be read afterwards.
  private func posted(_ scroll: Scroll) {
    scrolls.posted(scroll)
    #if DEBUG
      for line in scrollTimes.posted(scroll, at: elapsed()) {
        Log.picture.notice("Measured: \(line, privacy: .public)")
      }
    #endif
  }

  // Every scroll sequence still open closes where the pointer is on the display shown, else where it last went, once,
  // with no movement and nothing left over for the next.
  private func closeScrolls() {
    if let point = here ?? at {
      for scroll in scrolls.closing {
        if let event = InputEvents.scroll(scroll, at: point, modifiers: [], remainder: &remainder, source: source) {
          send(event)
          posted(scroll)
        }
      }
    }
    scrolls = ScrollSequences()
    #if DEBUG
      scrollTimes = ScrollTimes()
    #endif
    remainder = (0, 0)
  }

  // Where the viewer last put the pointer, on the display shown as it is now; nil when the viewer put it nowhere yet,
  // or the display is gone.
  private var here: CGPoint? {
    aim.flatMap { PointerMap.point(x: $0.x, y: $0.y, on: bounds(display)) }
  }

  // Where a held button comes up when no point of the display shown is known: the last posted, else where the pointer
  // is now.
  private var lastPoint: CGPoint? {
    at ?? CGEvent(source: nil)?.location
  }

  private func release() {
    closeScrolls()
    spacing.letGo()
    for code in state.held.keys {
      if let key = Key(code: code, down: false, modifiers: []),
        let event = InputEvents.key(key, repeating: false, source: source)
      {
        send(event)
      }
    }
    releaseButtons()
    state = InputState()
  }

  // Every button held comes up where the pointer last was.
  private func releaseButtons() {
    if let point = lastPoint {
      for button in state.held.buttons {
        if let click = Click(button: button, down: false, count: 1, x: 0, y: 0),
          let event = InputEvents.click(click, at: point, modifiers: [], source: source)
        {
          send(event)
        }
      }
    }
    state.buttonsUp()
    pressing.withLock { $0 = nil }
  }
}
