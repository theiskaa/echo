import CoreGraphics
import EchoFront
import EchoUI
import EchoWire
import Observation

/// Where the person's keys, clicks and scrolls on the stage go: to the Mac only while controlling, with the stage's
/// window key, its scene active, a live picture, and nothing over it (``InputRoute``). While a visit could be
/// controlled, a view on the stage takes the keys, watching too, so the control shortcut is caught and the modifier
/// keys held are known (``StageKeys``); any view taking them hands its presses here, and the keys row's keys come here
/// as theirs do. Everything held is let go in one place, ``letGo()``, as control stops for any reason: the keys held
/// and repeating, a remap, the keys row's latches and keys, the buttons held, a coast, and, through whoever follows the
/// input (``StageFollower``), whatever they have under way. What the keys row draws from and what the person last used
/// are observed, and whether input goes to the Mac, which dims the row while it doesn't, and how fingers point on the
/// picture, by touch or as a trackpad, which the stage's gestures and the row's mode key follow.
@Observable
final class StageInput {
  /// Whether input goes to the Mac now: the one answer every part of the stage reads.
  private(set) var controlling = false
  /// Whether a view on the stage takes the keys now: while a visit with a picture could be controlled, or control
  /// comes back with a paused one, and nothing is over it.
  @ObservationIgnored private(set) var takesKeys = false
  /// The arrow the keys row sends now and how many it has sent, which only the row reads, so the window isn't made
  /// again with each repeat.
  @ObservationIgnored let beat = KeyRowBeat()
  /// What the keys row draws from: its latches, and whether More's tray is open.
  private(set) var row = RowKeys().shown
  /// What the person last used on the picture, if anything yet.
  private(set) var lastInput: LastInput?
  /// How fingers point on the picture: where they tap, or moving Trackpad mode's pointer.
  var touchMode = TouchMode.touch {
    didSet {
      if touchMode == .trackpad, oldValue == .touch, let last = lastPointer {
        cursor.put(share: last)
      }
    }
  }
  /// What the stage tells whoever runs its visits.
  @ObservationIgnored var events = StageEvents.none
  /// The keyboard on the stage, the keys row's keys among its keys.
  @ObservationIgnored let keys: StageKeys
  /// This device's clipboard, read inside a paste.
  @ObservationIgnored let clipboard: MobileClipboard
  /// The visit's input, while there is a visit.
  @ObservationIgnored private(set) var visit: ViewerInput?

  /// The Mac's one pointer, from a trackpad, a mouse or fingers.
  @ObservationIgnored var pointer = StagePointer()
  /// Trackpad mode's pointer, which one finger moves.
  @ObservationIgnored var cursor = TouchCursor()
  /// The Mac trackpad's system swipes as fingers make them, and what the last left open there.
  @ObservationIgnored var swipe = SystemSwipe()
  // Where the Mac's pointer was last sent, as a share of the display, which Trackpad mode's pointer starts from.
  @ObservationIgnored private var lastPointer: CGPoint?
  @ObservationIgnored private var chrome: ViewerChromeState?
  @ObservationIgnored private var covered = false
  @ObservationIgnored private var isKey = false
  @ObservationIgnored private var isActive = false
  // The buttons whose press only ended Switch Apps, whose releases go nowhere.
  @ObservationIgnored private var picking: Set<UInt8> = []
  // Whoever follows the input, each by the object it is for, so one made again replaces the last.
  @ObservationIgnored private var followers: [ObjectIdentifier: StageFollower] = [:]

  /// Creates the stage's input, with no visit.
  ///
  /// - Parameters:
  ///   - clipboard: This device's clipboard, read inside the stage's paste.
  ///   - choice: Reads the person's choices for the keys.
  ///   - clock: What key repeats are timed on.
  init(clipboard: MobileClipboard, choice: @escaping () -> KeyboardChoice, clock: any Clock<Duration>) {
    self.clipboard = clipboard
    keys = StageKeys(choice: choice, clock: clock)
    keys.rowShown = { [weak self] in
      self?.row = $0
    }
    keys.rowBeat = { [weak self] in
      self?.beat.lit = $0.lit
      self?.beat.count = $0.count
    }
  }

  /// The modifiers of the modifier keys held, as their own presses showed them.
  var heldModifiers: Modifiers {
    keys.heldModifiers
  }

  /// Follows the input for `owner`, in place of what was following it for that object before.
  ///
  /// - Parameters:
  ///   - owner: What follows, as a view.
  ///   - follower: What it does.
  func follow(for owner: AnyObject, _ follower: StageFollower) {
    followers[ObjectIdentifier(owner)] = follower
  }

  /// Stops following the input for `owner`.
  ///
  /// - Parameter owner: What followed.
  func unfollow(for owner: AnyObject) {
    followers[ObjectIdentifier(owner)] = nil
  }

  /// A key went down on a view taking the keys.
  ///
  /// - Parameter press: The press.
  /// - Returns: Whether it goes on to the system.
  func began(_ press: KeyPress) -> Bool {
    note(.keyOrClick)
    swipe.forget()
    let outcome = keys.began(press)
    if outcome == .toggle {
      events.toggle()
    }
    return outcome == .passOn
  }

  /// A key came up on a view taking the keys, or its press was cancelled.
  ///
  /// - Parameter press: The press.
  /// - Returns: Whether it goes on to the system.
  func ended(_ press: KeyPress) -> Bool {
    keys.ended(press) == .passOn
  }

  /// Takes control or gives it back, as the menu's item does: once for each press of the shortcut, however often the
  /// menu's key repeats while it is held.
  func toggleFromMenu() {
    if keys.menuToggles() {
      events.toggle()
    }
  }

  /// Sends the Mac a key with ⌘ that iPadOS keeps, as Switch Apps sends ⌘Tab.
  ///
  /// - Parameter code: The key.
  func sendCommand(_ code: UInt16) {
    swipe.forget()
    keys.sendCommand(code)
  }

  /// The scene resigned active, as ⌘Tab, ⌘Space or ⌘H take the person to the iPad's own.
  ///
  /// - Parameter time: When, on the presses' clock.
  func resigned(at time: Duration) {
    keys.resigned(at: time)
  }

  /// The scene is active again: the line to show about how it left, if any. Asked once a leaving.
  ///
  /// - Parameter shown: How many times the line has shown before.
  /// - Returns: The line, or nil for none.
  func switchLine(shown: Int) -> SwitchHint? {
    keys.switchLine(shown: shown)
  }

  /// Whether the coast after a lift goes on.
  var isCoasting: Bool {
    pointer.isCoasting
  }

  /// A visit begins, or carries on after a pause: its input goes through `input`.
  ///
  /// - Parameter input: The visit's input.
  func begin(_ input: ViewerInput) {
    visit = input
    chrome = nil
    route()
  }

  /// The visit ended: nothing goes to the Mac.
  func end() {
    chrome = nil
    route()
    visit = nil
  }

  /// The visit as its window draws it now, which says whether the person controls.
  ///
  /// - Parameter chrome: Its chrome.
  func draw(_ chrome: ViewerChromeState) {
    self.chrome = chrome
    route()
  }

  /// Whether something is over the picture, as the list of Macs or Settings.
  ///
  /// - Parameter covered: Whether it is.
  func cover(_ covered: Bool) {
    self.covered = covered
    route()
  }

  /// Whether the stage's window is key.
  ///
  /// - Parameter isKey: Whether it is.
  func keyChanged(_ isKey: Bool) {
    self.isKey = isKey
    route()
  }

  /// Whether the stage's scene is active, in front and taking events.
  ///
  /// - Parameter isActive: Whether it is.
  func activeChanged(_ isActive: Bool) {
    self.isActive = isActive
    route()
  }

  /// Everything held on the Mac goes up, and everything under way here stops: keys, repeats, remaps, buttons, a coast,
  /// and whatever those following the input have under way, as the views' gestures and glides.
  func letGo() {
    keys.stop()
    pointer.letGo()
    picking = []
    for follower in followers.values {
      follower.letGo()
    }
    swipe.sent(.letGo(LetGo()))
    visit?.input(.letGo(LetGo()))
  }

  /// The pointer moved, hovering or dragging.
  ///
  /// - Parameters:
  ///   - point: Where it is, in the picture's own points from its top left.
  ///   - picture: The picture's size.
  func move(to point: CGPoint, in picture: CGSize) {
    send(pointer.move(to: point, in: picture))
  }

  /// A button went down, which closes More's tray over the picture. While watching, Control bounces instead.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire.
  ///   - point: Where the pointer is, in the picture's own points.
  ///   - picture: The picture's size.
  ///   - time: When it went down.
  ///   - input: What pressed it: a trackpad's or mouse's click, or a finger's or the Pencil's tap.
  ///   - reach: How far from the last press one may be and still count with it: a pointer's, or a finger's.
  func press(
    _ button: UInt8,
    at point: CGPoint,
    in picture: CGSize,
    time: Duration,
    by input: LastInput,
    reach: CGFloat = ClickCount.pointerReach
  ) {
    switch clickBegins(at: point, in: picture, by: input) {
    case .goes:
      for message in pointer.press(button, at: point, in: picture, time: time, reach: reach) {
        send(message)
      }
    case .picksApp:
      picking.insert(button)
    case .watching:
      break
    }
  }

  /// How a click begins.
  enum ClickStart {
    /// It goes to the Mac.
    case goes
    /// It only picked the app under the pointer in the Mac's switcher.
    case picksApp
    /// It went nowhere, as the person only watches: Control bounced.
    case watching
  }

  /// A click begins, which closes More's tray over the picture. While watching, Control bounces instead. While Switch
  /// Apps from the keys row holds ⌘, a click picks the app under the pointer: the pointer goes there and ⌘ comes up,
  /// and no click goes, which would land as a ⌘-click on whatever is under the switcher.
  ///
  /// - Parameters:
  ///   - point: Where it clicks, in the picture's own points.
  ///   - picture: The picture's size.
  ///   - input: What clicks: a trackpad's or mouse's click, or a finger's or the Pencil's tap.
  /// - Returns: How it begins.
  func clickBegins(at point: CGPoint, in picture: CGSize, by input: LastInput) -> ClickStart {
    note(input)
    guard controlling else {
      events.watchingInput()
      return .watching
    }
    closeTray()
    if keys.isSwitching {
      send(pointer.move(to: point, in: picture))
      keys.row { $0.endSwitch(held: $1) }
      return .picksApp
    }
    keys.row { $0.interrupt(held: $1) }
    return .goes
  }

  /// A button came up.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire.
  ///   - point: Where the pointer is, in the picture's own points.
  ///   - picture: The picture's size.
  func release(_ button: UInt8, at point: CGPoint, in picture: CGSize) {
    guard controlling, picking.remove(button) == nil else {
      return
    }
    send(pointer.release(button, at: point, in: picture))
    keys.row { $0.use(held: $1) }
  }

  /// A trackpad's two fingers scrolled.
  ///
  /// - Parameters:
  ///   - translation: The movement since the last, in points.
  ///   - phase: Where the gesture is.
  func scroll(_ translation: CGPoint, phase: ScrollPhase) {
    guard controlling else {
      return
    }
    if phase == .began {
      closeTray()
      keys.row { $0.interrupt(held: $1) }
    }
    for message in pointer.scroll(translation, phase: phase) {
      send(message)
    }
    if phase == .ended || phase == .cancelled {
      keys.row { $0.use(held: $1) }
    }
  }

  /// A mouse wheel stepped.
  ///
  /// - Parameter translation: The movement, in points.
  func wheel(_ translation: CGPoint) {
    guard controlling else {
      return
    }
    closeTray()
    keys.row { $0.interrupt(held: $1) }
    for message in pointer.wheel(translation, pointsPerNotch: nil) {
      send(message)
    }
    keys.row { $0.use(held: $1) }
  }

  /// The fingers lifted after a scroll: whether it coasts, as the stage's refreshes then step it.
  ///
  /// - Parameters:
  ///   - velocity: Their speed, in points a second.
  ///   - now: When, on the refreshes' clock.
  /// - Returns: Whether it coasts.
  func lift(_ velocity: CGPoint, at now: Duration) -> Bool {
    controlling && pointer.lift(velocity, at: now)
  }

  /// A refresh while coasting.
  ///
  /// - Parameter now: When, on the refreshes' clock.
  /// - Returns: Whether it still coasts.
  func coast(at now: Duration) -> Bool {
    send(pointer.coast(at: now))
    return pointer.isCoasting
  }

  /// UIKit made its paste, of a ⌘V or of its menu's Paste: what was copied here is read now, inside it, and goes ahead
  /// of the ⌘V.
  func paste() {
    guard let pasted = keys.paste(), let visit else {
      return
    }
    clipboard.pasting()
    visit.paste(pasted.down)
    if let up = pasted.up {
      visit.input(.key(up))
      keys.row { $0.use(held: $1) }
    }
  }

  // Whether input goes to the Mac, and whether the keys are taken, as the window, the scene, the visit and what is
  // over the picture stand now. Control stopping lets everything go.
  private func route() {
    let focus = WindowFocus(isKey: isKey && isActive)
    let wanted = InputRoute.isControlling(focus, chrome, covered: covered) && visit != nil
    // Not while covered, so a field over the picture keeps the keys; the menu's item still takes the shortcut then.
    let taking = !covered && InputRoute.caught(focus, chrome, systemShortcuts: false, covered: covered) != .nothing
    // Once no view on the stage takes the keys, their ups go elsewhere: which modifiers are held is no longer known.
    if !taking, takesKeys {
      keys.forgetHeld()
    }
    if wanted != controlling {
      controlling = wanted
      if wanted, let visit {
        keys.start(visit)
      } else {
        letGo()
      }
      for follower in followers.values {
        follower.controlChanged(wanted)
      }
    }
    if taking != takesKeys {
      takesKeys = taking
      for follower in followers.values {
        follower.keysChanged(taking)
      }
    }
  }

  /// A hardware keyboard was attached: it is what the person is about to type on, so the keys row gives way at once,
  /// as after a key typed on it. A keyboard going changes nothing here: with none attached, the row shows by itself.
  func keyboardAttached() {
    note(.keyOrClick)
  }

  /// What the person last used on the picture.
  ///
  /// - Parameter input: What they used.
  func note(_ input: LastInput) {
    if lastInput != input {
      lastInput = input
    }
  }

  /// Sends a message to the Mac, while controlling.
  ///
  /// - Parameter message: The message; nothing goes for none.
  func send(_ message: InputMessage?) {
    guard controlling, let message else {
      return
    }
    swipe.sent(message)
    switch message {
    case .pointer(let moved):
      lastPointer = Self.share(moved.x, moved.y)
    case .click(let click):
      lastPointer = Self.share(click.x, click.y)
    default:
      break
    }
    #if DEBUG
      if case .click(let click) = message {
        StageTrace.write("sent button \(click.button) \(click.down ? "down" : "up") count \(click.count)")
      }
    #endif
    visit?.input(message)
  }

  // A place on the wire as a share of the display.
  private static func share(_ x: UInt16, _ y: UInt16) -> CGPoint {
    CGPoint(x: Double(x) / Pointer.scale, y: Double(y) / Pointer.scale)
  }
}
