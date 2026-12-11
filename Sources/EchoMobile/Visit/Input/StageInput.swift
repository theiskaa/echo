import CoreGraphics
import EchoFront
import EchoUI
import EchoWire
import Observation

/// Where the person's keys, clicks, scrolls and fingers on the stage go: to the Mac only while controlling
/// (``InputRoute``). Everything held is let go in one place, ``letGo()``, as control stops for any reason, and
/// everything that goes to the Mac passes one place, which Trackpad mode's pointer and the system swipes follow. A
/// modifier held once is used up by a click's up or a scroll's end, never by a system action.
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
  private(set) var row = KeyRowPresses().shown
  /// What the person last used on the picture, if anything yet.
  private(set) var lastInput: LastInput?
  /// Whether the person has moved Trackpad mode's pointer with a finger and tapped to click, so the trackpad's
  /// first-use card has done its work.
  private(set) var learnedTrackpad = false
  // What of the trackpad the person has used: a finger moving the pointer, and a tap.
  @ObservationIgnored private var trackpadUse = (moved: false, tapped: false)
  /// Whether the on-screen keyboard is up while controlling: asked for with the keys row's Keyboard key, or brought as
  /// focus on the Mac entered a field.
  var typing = false {
    didSet {
      guard typing != oldValue else {
        return
      }
      for follower in followers.values {
        follower.keysChanged()
      }
    }
  }
  /// Whether the field on the Mac the keyboard types into is a password field, so the keyboard learns and keeps
  /// nothing, and nothing typed is kept here.
  @ObservationIgnored var secret = false {
    didSet {
      guard secret != oldValue else {
        return
      }
      buffer.secret = secret
      forgetTail()
      for follower in followers.values {
        follower.keysChanged()
      }
    }
  }
  /// Whether a hardware keyboard is attached, which the person types on, so the on-screen keyboard follows no focus:
  /// as GameController or Echo's own keyboard tells, or as a key comes from one.
  /// One newly attached is what the person is about to type on: the on-screen keyboard goes, and the keys row gives way
  /// at once, as after a key typed on it. With none attached, the row shows by itself.
  var hardwareKeyboard: Bool {
    didSet {
      guard hardwareKeyboard != oldValue else {
        return
      }
      if hardwareKeyboard {
        typing = false
        note(.keyOrClick)
      }
      askForFocus()
    }
  }
  /// What the strip shows of what is typed: text waiting, an input method's composition, and its note.
  var typed = TypingShown()
  /// The text the on-screen keyboard reads and writes.
  @ObservationIgnored var buffer = TypingBuffer()
  /// When typed text waits rather than going, which the text follows.
  @ObservationIgnored var hold = HeldText() {
    didSet {
      buffer.holds = hold.holds
    }
  }
  /// Time since the input was made, which text sent from the strip is timed by.
  @ObservationIgnored let elapsed: () -> Duration
  /// How fingers point on the picture: where they tap, or moving Trackpad mode's pointer.
  var touchMode: TouchMode {
    get {
      access(keyPath: \.touchMode)
      return touch.mode
    }
    set {
      withMutation(keyPath: \.touchMode) {
        touch.mode = newValue
      }
    }
  }
  /// Whether the picture's room is a trackpad now: while the person controls the Mac in Trackpad mode, when a finger
  /// anywhere in it moves the pointer.
  var roomIsTrackpad: Bool {
    controlling && touchMode == .trackpad
  }
  /// What the stage tells whoever runs its visits.
  @ObservationIgnored var events = StageEvents.none
  /// When the on-screen keyboard follows the Mac's focus.
  @ObservationIgnored var fieldKeyboard = FieldKeyboard()
  /// Whether the visit was told the stage wants the Mac's focus.
  @ObservationIgnored var focusWanted = false
  /// The keyboard on the stage, the keys row's keys among its keys.
  @ObservationIgnored let keys: StageKeys
  /// This device's clipboard, read inside a paste.
  @ObservationIgnored let clipboard: MobileClipboard
  /// The visit's input, while there is a visit.
  @ObservationIgnored private(set) var visit: VisitInput?

  // The Mac's one pointer, from a trackpad, a mouse or fingers.
  @ObservationIgnored private var pointer = StagePointer()
  // How fingers point, Trackpad mode's pointer and drag, and what the system swipes left open.
  @ObservationIgnored private var touch = TouchInput()
  @ObservationIgnored private(set) var chrome: ViewerChromeState?
  @ObservationIgnored private var covered = false
  @ObservationIgnored private var keyHolders = StageKeyHolders()
  @ObservationIgnored private var isActive = false
  // The buttons whose press only ended Switch Apps, whose releases go nowhere.
  @ObservationIgnored private var picking: Set<UInt8> = []
  /// The modifiers the Mac holds down from here: those of the last key sent, which the shared Mac gives what follows,
  /// after the remaps.
  @ObservationIgnored private(set) var macModifiers: Modifiers = []
  #if DEBUG
    // What the route last read, so each change is logged once.
    @ObservationIgnored private var lastRouted = ""
  #endif
  // Whoever follows the input, each by the object it is for, so one made again replaces the last.
  @ObservationIgnored private(set) var followers: [ObjectIdentifier: StageFollower] = [:]

  /// Creates the stage's input, with no visit.
  ///
  /// - Parameters:
  ///   - clipboard: This device's clipboard, read inside the stage's paste.
  ///   - choice: Reads the person's choices for the keys.
  ///   - clock: What key repeats are timed on.
  ///   - hardwareKeyboard: Whether a hardware keyboard is attached at first.
  init(
    clipboard: MobileClipboard,
    choice: @escaping () -> KeyboardChoice,
    clock: any Clock<Duration>,
    hardwareKeyboard: Bool = false
  ) {
    self.clipboard = clipboard
    self.hardwareKeyboard = hardwareKeyboard
    elapsed = clock.elapsed()
    keys = StageKeys(choice: choice, clock: clock)
    keys.rowShown = { [weak self] in
      self?.row = $0
    }
    keys.rowBeat = { [weak self] in
      self?.beat.lit = $0.lit
      self?.beat.count = $0.count
    }
    keys.sent = { [weak self] in
      self?.noted($0)
    }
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

  /// A key went down on a view taking the keys. Only a hardware keyboard's keys come here, so one is attached.
  ///
  /// - Returns: Whether it goes on to the system.
  func began(_ press: KeyPress) -> Bool {
    hardwareKeyboard = true
    note(.keyOrClick)
    forgetTail()
    let outcome = keys.began(press)
    if outcome == .toggle {
      events.toggle()
    }
    return outcome == .passOn
  }

  /// A key came up on a view taking the keys, or its press was cancelled.
  ///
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

  /// Whether the coast after a lift goes on.
  var isCoasting: Bool {
    pointer.isCoasting
  }

  /// A visit begins, or carries on after a pause: its input goes through `input`.
  ///
  /// - Parameter input: The visit's input.
  func begin(_ input: VisitInput) {
    visit = input
    chrome = nil
    route()
  }

  /// The visit ended: nothing goes to the Mac, and nothing typed waits for it.
  func end() {
    chrome = nil
    route()
    visit = nil
    endTyping()
  }

  /// The visit as its window draws it now, which says whether the person controls.
  ///
  /// - Parameter chrome: Its chrome.
  func draw(_ chrome: ViewerChromeState) {
    self.chrome = chrome
    route()
    pauseTyping(chrome.dimmed)
  }

  /// Whether something is over the picture, as the list of Macs, Settings or the saving mark's card.
  ///
  /// - Parameter covered: Whether it is.
  func cover(_ covered: Bool) {
    self.covered = covered
    route()
  }

  /// Whether a stage showing the pane has the keys (``StageFocus``), as it says while in a window.
  ///
  /// - Parameters:
  ///   - isKey: Whether it has them; nil once it has left its window.
  ///   - stage: The stage.
  func keyChanged(_ isKey: Bool?, for stage: AnyObject) {
    keyHolders.report(ObjectIdentifier(stage), hasKeys: isKey)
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
  /// and whatever those following the input have under way, as the views' gestures and glides. The on-screen keyboard
  /// goes too, but for a pause control comes back from, through which what is typed waits.
  func letGo() {
    typing = typing && chrome?.controlReturns == true
    forgetTail()
    keys.stop()
    pointer.letGo()
    picking = []
    for follower in followers.values {
      follower.letGo()
    }
    noted(.letGo(LetGo()))
    visit?.input(.letGo(LetGo()))
  }

  /// The pointer moved, hovering or dragging.
  ///
  /// - Parameters:
  ///   - point: Where it is, in the picture's own points from its top left.
  ///   - picture: The picture's size.
  ///   - input: What moved it, when that is what the person last used: the Pencil's hover is touch.
  func move(to point: CGPoint, in picture: CGSize, by input: LastInput? = nil) {
    if let input {
      note(input)
    }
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
  /// - Returns: How the click began.
  @discardableResult
  func press(
    _ button: UInt8,
    at point: CGPoint,
    in picture: CGSize,
    time: Duration,
    by input: LastInput,
    reach: CGFloat
  ) -> ClickStart {
    let start = clickBegins(at: point, in: picture, by: input)
    switch start {
    case .goes:
      for message in pointer.press(button, at: point, in: picture, time: time, reach: reach) {
        send(message)
      }
    case .picksApp:
      picking.insert(button)
    case .watching:
      break
    }
    return start
  }

  /// How a click begins.
  enum ClickStart {
    /// It goes to the Mac.
    case goes
    /// It only picked the app under the pointer in the Mac's switcher.
    case picksApp
    /// It went nowhere: the person only watches and Control bounced, or the list of Macs covered the picture and went.
    case watching
  }

  /// A click begins, which closes More's tray over the picture. While the list of Macs covers the picture, the click
  /// only asks for it to go, as a click beside a sidebar over a page does. While watching, Control bounces. While
  /// Switch Apps from the keys row holds ⌘, a click picks the app under the pointer: the pointer goes there and ⌘ comes
  /// up, and no click goes, which would land as a ⌘-click on whatever is under the switcher.
  ///
  /// - Parameters:
  ///   - point: Where it clicks, in the picture's own points.
  ///   - picture: The picture's size.
  ///   - input: What clicks: a trackpad's or mouse's click, or a finger's or the Pencil's tap.
  /// - Returns: How it begins.
  func clickBegins(at point: CGPoint, in picture: CGSize, by input: LastInput) -> ClickStart {
    note(input)
    guard !covered else {
      events.uncover()
      return .watching
    }
    guard controlling else {
      events.watchingInput()
      return .watching
    }
    forgetTail()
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
    noted(.key(pasted.down))
    if let up = pasted.up {
      visit.input(.key(up))
      noted(.key(up))
      keys.row { $0.use(held: $1) }
    }
  }

  /// The row's Paste: what was copied here is read now, in the person's tap, which iOS may ask them to allow, and goes
  /// to the Mac ahead of ⌘V with the latched modifiers, as the stage's own paste sends it, then V's up, then the
  /// modifiers held once come up, each waiting behind the paste being read. When nothing was copied, or the person
  /// didn't allow the read, nothing goes. A copy marked private is never read, and the ⌘V pastes what the Mac holds.
  func pasteFromRow() {
    guard let visit, controlling, clipboard.pastingFromRow(), let pasted = keys.rowPaste() else {
      return
    }
    visit.paste(pasted.down)
    noted(.key(pasted.down))
    visit.input(.key(pasted.up))
    noted(.key(pasted.up))
    keys.row { $0.use(held: $1) }
  }

  // Whether input goes to the Mac, and whether the keys are taken, as the window, the scene, the visit and what is
  // over the picture stand now. Control stopping lets everything go.
  private func route() {
    let isKey = keyHolders.hasKeys
    let focus = WindowFocus(isKey: isKey && isActive)
    let wanted = InputRoute.isControlling(focus, chrome, covered: covered) && visit != nil
    #if DEBUG
      let shown = chrome.map {
        "mode \($0.mode) picture \($0.hasPicture) paused \($0.reconnecting != nil) message \($0.message != nil)"
      }
      let routed =
        "key \(isKey) active \(isActive) covered \(covered) \(shown ?? "no chrome") visit \(visit != nil) wanted \(wanted)"
      if routed != lastRouted {
        lastRouted = routed
        Log.input.notice("Route: \(routed, privacy: .public)")
      }
    #endif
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
        follower.keysChanged()
      }
    }
    askForFocus()
  }

  /// Where Trackpad mode's pointer is on the picture: where the Mac's pointer was last sent.
  ///
  /// - Parameter picture: The picture's size.
  /// - Returns: The point, in the picture's own points.
  func pointerPoint(in picture: CGSize) -> CGPoint {
    touch.cursor.point(in: picture)
  }

  /// Where a gesture of fingers that landed at `point` acts: there in Touch mode, at the drawn pointer in Trackpad
  /// mode.
  ///
  /// - Parameters:
  ///   - point: Where the fingers landed, in the picture's own points.
  ///   - picture: The picture's size.
  /// - Returns: The place.
  func place(_ point: CGPoint, in picture: CGSize) -> TouchInput.Place {
    touch.place(point, in: picture)
  }

  /// A finger landed on the picture, once for each touch: a coast under way ends, as a finger on a Mac's trackpad ends
  /// one, and in Trackpad mode a finger landing soon after a tap is to drag.
  ///
  /// - Parameter time: When it landed.
  func fingerLanded(at time: Duration) {
    if pointer.isCoasting {
      send(pointer.endCoast())
    }
    touch.landed(at: time)
  }

  /// Fingers tapped: the pointer goes where it clicks and the button goes down and up at once, counted as a Mac counts
  /// clicks: in Touch mode where they landed, a counted tap where its row began, and in Trackpad mode at the pointer,
  /// whose tap of one finger arms a drag for a finger landing soon after. While watching or covered, nothing clicks.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire: 0 for one finger, 1 for two.
  ///   - point: Where they landed, in the picture's own points.
  ///   - picture: The picture's size.
  ///   - time: When.
  /// - Returns: Where it clicked; nil while watching or covered.
  @discardableResult
  func tap(_ button: UInt8, at point: CGPoint, in picture: CGSize, time: Duration) -> TouchInput.Place? {
    let place = touch.place(point, in: picture)
    switch clickBegins(at: place.point, in: picture, by: .touch) {
    case .watching:
      return nil
    case .picksApp:
      return place
    case .goes:
      for message in pointer.tap(button, at: place.point, in: picture, time: time, reach: touch.reach) {
        send(message)
      }
      touch.tapped(button, at: time)
      usedTrackpad(tapped: true)
      keys.row { $0.use(held: $1) }
      return place
    }
  }

  /// A hold pressed: its button goes down where the finger is in Touch mode, at the pointer in Trackpad mode.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire.
  ///   - point: Where the finger is, in the picture's own points.
  ///   - picture: The picture's size.
  ///   - time: When.
  /// - Returns: Where it went down; nil while watching or covered.
  @discardableResult
  func holdPressed(_ button: UInt8, at point: CGPoint, in picture: CGSize, time: Duration) -> TouchInput.Place? {
    let place = touch.place(point, in: picture)
    let start = press(button, at: place.point, in: picture, time: time, by: .touch, reach: touch.reach)
    return start == .watching ? nil : place
  }

  /// The finger holding moved: in Touch mode the pointer follows it, its button held; in Trackpad mode it moves the
  /// pointer by its travel.
  ///
  /// - Parameters:
  ///   - point: Where it is, in the picture's own points.
  ///   - finger: How it moved.
  ///   - picture: The picture's size.
  /// - Returns: Where the pointer is now.
  @discardableResult
  func holdMoved(to point: CGPoint, as finger: FingerMove, in picture: CGSize) -> TouchInput.Place {
    switch touch.place(point, in: picture) {
    case .finger(let point):
      note(.touch)
      move(to: point, in: picture)
      return .finger(point)
    case .pointer:
      return .pointer(pointerMoved(finger, in: picture))
    }
  }

  /// The finger holding lifted, or its hold ended: the button comes up where the Mac's pointer was last sent, however
  /// fingers point by then, and wherever a finger that joined it moved the hold's middle.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire.
  ///   - picture: The picture's size.
  func holdLifted(_ button: UInt8, in picture: CGSize) {
    release(button, at: touch.cursor.point(in: picture), in: picture)
  }

  /// One finger began to move Trackpad mode's pointer: landing soon after a tap, its button goes down at the pointer
  /// first, as a single click, not as the tap's second, which a Mac would drag as a double click.
  ///
  /// - Parameters:
  ///   - finger: How it moved since it landed.
  ///   - picture: The picture's size on the glass.
  /// - Returns: Where the pointer is now, in the picture's own points.
  @discardableResult
  func pointerPanBegan(_ finger: FingerMove, in picture: CGSize) -> CGPoint {
    if touch.pointerPanBegan() {
      pointer.startOver()
      press(
        Click.primary,
        at: touch.cursor.point(in: picture),
        in: picture,
        time: finger.time,
        by: .touch,
        reach: ClickCount.pointerReach
      )
    }
    return pointerMoved(finger, in: picture)
  }

  /// The finger moving Trackpad mode's pointer lifted, or its pan ended: a drag lets its button up where the pointer
  /// is, however fingers point by then.
  ///
  /// - Parameter picture: The picture's size.
  func pointerPanEnded(in picture: CGSize) {
    if touch.pointerPanEnded() {
      release(Click.primary, at: touch.cursor.point(in: picture), in: picture)
    }
  }

  /// The picture glided under Trackpad mode's pointer, which stays where it is on the glass: it is over another point
  /// of the picture now, where the Mac's pointer goes.
  ///
  /// - Parameters:
  ///   - point: The point of the picture under it now, in the picture's own points.
  ///   - picture: The picture's size.
  func pointerGlided(to point: CGPoint, in picture: CGSize) {
    touch.cursor.put(at: point, in: picture)
    send(pointer.move(to: point, in: picture))
  }

  /// Two fingers on the glass scrolled, as far on the Mac as they moved over the picture. In Touch mode the pointer
  /// goes to their middle as they begin, so the Mac scrolls what is under them; in Trackpad mode it scrolls where the
  /// pointer is.
  ///
  /// - Parameters:
  ///   - translation: Their movement since the last, in the stage's points.
  ///   - middle: Their middle, in the picture's own points.
  ///   - picture: The picture's size on the stage.
  ///   - display: The shown display's size in the Mac's points.
  ///   - phase: Where the gesture is.
  func touchScroll(
    _ translation: CGPoint,
    at middle: CGPoint,
    picture: CGSize,
    display: CGSize,
    phase: ScrollPhase
  ) {
    guard controlling else {
      return
    }
    if phase == .began {
      note(.touch)
      closeTray()
      keys.row { $0.interrupt(held: $1) }
      if case .finger(let middle) = touch.place(middle, in: picture) {
        send(pointer.move(to: middle, in: picture))
      }
    }
    for message in pointer.touchScroll(translation, picture: picture, display: display, phase: phase) {
      send(message)
    }
    if phase == .ended || phase == .cancelled {
      keys.row { $0.use(held: $1) }
    }
  }

  /// Two fingers lifted from a scroll: whether it coasts, at the speed they had over the picture, as the stage's
  /// refreshes then step it.
  ///
  /// - Parameters:
  ///   - velocity: Their speed, in the stage's points a second.
  ///   - picture: The picture's size on the stage.
  ///   - display: The shown display's size in the Mac's points.
  ///   - now: When, on the refreshes' clock.
  /// - Returns: Whether it coasts.
  func touchLift(_ velocity: CGPoint, picture: CGSize, display: CGSize, at now: Duration) -> Bool {
    controlling && pointer.touchLift(velocity, picture: picture, display: display, at: now)
  }

  /// A finger swiped in from an edge of the picture: the Mac's pointer goes to that edge of its display, with no
  /// click, so the Mac shows its hidden Dock or menu bar.
  ///
  /// - Parameters:
  ///   - point: The edge's point, in the picture's own points (``EdgeReach``).
  ///   - picture: The picture's size.
  /// - Returns: The edge's point, where the pointer went; nil while watching.
  @discardableResult
  func reachEdge(_ point: CGPoint, in picture: CGSize) -> CGPoint? {
    note(.touch)
    guard controlling else {
      return nil
    }
    closeTray()
    send(pointer.move(to: point, in: picture))
    return point
  }

  /// Three fingers tapped: Look Up, at their middle in Touch mode, where the pointer goes first, and at the pointer in
  /// Trackpad mode.
  ///
  /// - Parameters:
  ///   - middle: Their middle, in the picture's own points.
  ///   - picture: The picture's size.
  func lookUp(at middle: CGPoint, in picture: CGSize) {
    note(.touch)
    guard controlling else {
      return
    }
    closeTray()
    if case .finger(let middle) = touch.place(middle, in: picture) {
      send(pointer.move(to: middle, in: picture))
    }
    systemAction(.lookUp)
  }

  /// Fingers began a system swipe.
  ///
  /// - Parameter fingers: Which fingers make it.
  func swipeBegan(_ fingers: SystemSwipe.Fingers) {
    note(.touch)
    touch.swipe.began(fingers)
  }

  /// The swiping fingers moved: once the swipe's direction is decided, its action goes, once.
  ///
  /// - Parameter travel: Their middle's travel since they landed, in the window's points.
  func swipeMoved(by travel: CGPoint) {
    if let action = touch.swipe.moved(by: travel) {
      systemAction(action)
    }
  }

  /// The swiping fingers lifted, or their pan was cancelled.
  func swipeEnded() {
    touch.swipe.ended()
  }

  /// A system action, from a gesture or More's key for it: it goes for the Mac to carry out its own way, after Switch
  /// Apps' ⌘ comes up; no latch goes with it, and none is used up.
  func systemAction(_ action: SystemAction) {
    guard controlling else {
      return
    }
    keys.row { $0.interrupt(held: $1) }
    send(.systemAction(SystemActionRequest(action)))
  }

  /// One finger moved Trackpad mode's pointer, by its travel, farther when it is fast; a button held goes with it.
  ///
  /// - Parameters:
  ///   - finger: How it moved since the last.
  ///   - picture: The picture's size on the glass.
  /// - Returns: Where the pointer is now, in the picture's own points.
  @discardableResult
  func pointerMoved(_ finger: FingerMove, in picture: CGSize) -> CGPoint {
    note(.touch)
    let point = touch.cursor.move(
      by: finger.travel,
      speed: finger.speed,
      at: finger.time,
      display: finger.display,
      in: picture
    )
    send(pointer.move(to: point, in: picture))
    usedTrackpad(moved: true)
    return point
  }

  // The person used the trackpad: once a finger has moved the pointer and a tap clicked in Trackpad mode, they know it.
  private func usedTrackpad(moved: Bool = false, tapped: Bool = false) {
    guard touchMode == .trackpad, !learnedTrackpad else {
      return
    }
    trackpadUse.moved = trackpadUse.moved || moved
    trackpadUse.tapped = trackpadUse.tapped || tapped
    if trackpadUse.moved, trackpadUse.tapped {
      learnedTrackpad = true
    }
  }

  // What the person last used on the picture.
  private func note(_ input: LastInput) {
    if lastInput != input {
      lastInput = input
    }
  }

  /// A message goes to the Mac, while controlling.
  func send(_ message: InputMessage?) {
    guard controlling, let message else {
      return
    }
    noted(message)
    visit?.input(message)
  }

  /// Everything that goes to the Mac comes here as it goes, from the pointer, the keys, the pastes and the typing, and
  /// the let go: Trackpad mode's pointer stays where the Mac's was sent, the system swipes forget what they left open,
  /// and the modifiers the Mac holds are kept.
  func noted(_ message: InputMessage) {
    touch.noted(message)
    switch message {
    case .key(let key):
      macModifiers = key.modifiers
      tellKeyTyped()
    case .text:
      tellKeyTyped()
    case .letGo:
      macModifiers = []
    default:
      break
    }
  }

  // A key or text went to the Mac: whoever follows the input is told.
  private func tellKeyTyped() {
    for follower in followers.values {
      follower.typed()
    }
  }
}
