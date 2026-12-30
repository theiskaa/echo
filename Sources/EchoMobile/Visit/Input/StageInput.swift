import CoreGraphics
import EchoFront
import EchoLink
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
  // Whether the card of the Mac's windows opens as control begins.
  private var windowsWait = false
  /// Whether a view on the stage takes the keys now: while a visit with a picture could be controlled, or control
  /// comes back with a paused one, and nothing is over it.
  @ObservationIgnored private(set) var takesKeys = false
  /// The arrow the keys row sends now and how many it has sent, which only the row reads, so the window isn't made
  /// again with each repeat.
  @ObservationIgnored let beat = KeyRowBeat()
  /// What the keys row draws from: its latches, whether the shortcut keys stand in its middle, and whether the list
  /// of every key is open.
  private(set) var row = KeyRowPresses().shown
  /// What the person last used on the picture, if anything yet.
  private(set) var lastInput: LastInput?
  /// The trackpad's lesson while it runs; nil otherwise. Its steps pass only while the room is a trackpad, where it
  /// shows. Unobserved, as it counts a finger's travel on every move: views read ``lessonStep``.
  @ObservationIgnored private(set) var lesson: TrackpadLesson? {
    didSet {
      lessonStep = lesson?.step
    }
  }
  /// The step of the trackpad's lesson under way; nil while none runs. It changes only as a step passes, so a finger
  /// on its way to passing one makes the window again on no frame.
  private(set) var lessonStep: PadGesture?
  /// Whether the lesson ran to its end or was skipped since it last began, so it needn't show again.
  private(set) var lessonEnded = false
  // What of the fingers' input reaches the Mac while the lesson is practised.
  @ObservationIgnored private(set) var practice = PracticeGate()
  // Where the on-screen keyboard stands: asked for with the keys row's Keyboard key, or brought as focus on the Mac
  // entered a field. Its going lets everything held come up, a held Delete first.
  private var keyboard = OnScreenKeyboard.away {
    didSet {
      guard keyboard != oldValue else {
        return
      }
      if keyboard == .away {
        keyboardLent = false
      }
      if oldValue == .up {
        keyboardWent()
      } else if typing, words.isEmpty {
        line = events.lineKept()
      }
      showTyped()
      for follower in followers.values {
        follower.keysChanged()
      }
    }
  }
  /// Whether the on-screen keyboard is up. Asked for while the person talks to type, it waits until they are done.
  var typing: Bool {
    get {
      keyboard == .up
    }
    set {
      keyboard = !newValue ? .away : endTalk == nil ? .up : .returns
    }
  }
  /// Whether the on-screen keyboard is up, or comes back by itself.
  var keyboardAsked: Bool {
    keyboard != .away
  }
  /// Whether the person writes a line here before it goes, in Line, rather than each key going as it is typed, in
  /// Live: the keyboard corrects and predicts, and Line keeps every key typed on its line until Insert. Held text's
  /// own.
  var line: Bool {
    get {
      words.hold.line
    }
    set {
      guard newValue != words.hold.line else {
        return
      }
      words.hold.line = newValue
      typingChanged()
      words.lineChanged()
    }
  }
  /// Where the person last clicked with the primary button while controlling, as shares of the display; nil before
  /// any, and once the visit, its session or the display changes. Only the view ever goes back there.
  @ObservationIgnored var lastClick: CGPoint?
  /// Where the Mac's pointer was last placed from here, by a move or a click that went there, as the wire places it;
  /// nil before any, and once the visit, its session or the display changes. Files sent from a picker land there.
  @ObservationIgnored var pointerPlace: PointerPlace?
  /// Where the zoom to type aims while the Mac names no caret: about the last click, once typing starts soon after it.
  @ObservationIgnored var clickAim = ClickAim()
  // Whether the stage was last told in front.
  @ObservationIgnored private var wasInFront = false
  // The hardware keys that went down into the line, or into what else they write here (``writesHere(_:)``), rather
  // than to the Mac, so each comes up there too.
  @ObservationIgnored var lineKeys: Set<Int> = []
  // The hardware keys taken here, as the line's ⌘Return and what is written here with no text input up, which neither
  // the system nor the Mac saw go down.
  @ObservationIgnored var lineTaken: Set<Int> = []
  /// The row's keys that went down into the line rather than to the Mac, so each comes up there too.
  @ObservationIgnored var lineRowKeys: Set<KeyRowKey> = []
  /// Whether the field on the Mac the keyboard types into is a password field, so the keyboard learns and keeps
  /// nothing, and nothing typed is kept here. The typed text's own.
  var secret: Bool {
    get {
      words.buffer.secret
    }
    set {
      guard newValue != words.buffer.secret else {
        return
      }
      words.buffer.secret = newValue
      typingChanged()
    }
  }
  /// Whether a hardware keyboard is attached, which the person types on, so the on-screen keyboard follows no focus:
  /// as GameController or Echo's own keyboard tells, or as a key comes from one.
  /// One newly attached is what the person is about to type on: the on-screen keyboard goes for good, unless it writes
  /// a line in Line, or will as it comes back, an empty line too, which the keyboard's keys go on writing. The keys row
  /// gives way at once, as after a key typed on it.
  /// With none attached, the row shows by itself, and whatever the last one held comes up on the Mac, as its ups may
  /// never come.
  var hardwareKeyboard: Bool {
    didSet {
      guard hardwareKeyboard != oldValue else {
        return
      }
      if hardwareKeyboard {
        if !line || secret {
          typing = false
        }
        note(.keyOrClick)
      } else {
        lineKeys = []
        lineTaken = []
        keys.keyboardGone()
      }
    }
  }
  /// What the strip shows of what is typed: text waiting, an input method's composition, and its note.
  var typed = TypingShown()
  /// Whether a line waits in Line: text, or a word being chosen, written here for a field that isn't a password field.
  var lineWaits: Bool {
    line && !secret && !words.isEmpty
  }
  /// Whether Line owns the keys that edit text: from the keyboard coming up in Line until the person leaves Line or
  /// puts the keyboard away, an empty line too, so a Delete past the line's start or a Return with nothing written
  /// never edits the Mac's document. Never for a password field, of which nothing is kept here.
  var lineEdits: Bool {
    line && typing && !secret
  }
  /// What is typed and dictated.
  @ObservationIgnored var words = TypingState()
  /// What key repeats and changes to dictated words are timed on.
  @ObservationIgnored let clock: any Clock<Duration>
  /// Time since the input was made, which text sent from the strip is timed by.
  @ObservationIgnored let elapsed: () -> Duration
  /// What the person feels of the keys row and the stage's touches.
  @ObservationIgnored let haptics: Haptics
  /// How fingers point on the picture: where they tap, or moving Trackpad mode's pointer.
  var touchMode: TouchMode {
    get {
      access(keyPath: \.touchMode)
      return touch.mode
    }
    set {
      // The way to point changing while controlling settles the old gestures first: a button they hold comes up, and
      // a stroke still deciding is forgotten, so nothing of it lands by the new way.
      if controlling, newValue != touch.mode {
        letGoOfPointer()
      }
      withMutation(keyPath: \.touchMode) {
        touch.mode = newValue
      }
      trackpadRoomChanged()
    }
  }
  /// Whether the picture's room is laid out as a trackpad: wherever fingers point in Trackpad mode, watching or
  /// controlling, so taking control, giving it back or a reconnect moves nothing in the room.
  var roomIsTrackpad: Bool {
    touchMode == .trackpad
  }
  /// Whether the trackpad takes fingers now: while the person controls the Mac in Trackpad mode, when a finger
  /// anywhere in the room moves the pointer.
  var padIsLive: Bool {
    controlling && roomIsTrackpad
  }
  /// What the stage tells whoever runs its visits.
  @ObservationIgnored var events = StageEvents.none
  /// When the on-screen keyboard follows the Mac's focus.
  @ObservationIgnored var fieldKeyboard = FieldKeyboard()
  /// Ends the talk under way as the person asks with a hardware key, or with no end as the visit it is on is over; nil
  /// while nobody talks to type. The on-screen keyboard is away for as long as they talk, so the words have its room
  /// rather than the picture's, and then back where it was up.
  @ObservationIgnored var endTalk: ((TalkEnd?) -> Void)? {
    didSet {
      if (oldValue == nil) != (endTalk == nil) {
        route()
      }
    }
  }
  /// While the person talks, has last words that still settle go to the Mac as they are, before what is typed or
  /// clicked next.
  @ObservationIgnored var settleTalk: (() -> Void)?
  /// While the microphone is open, has the word at a point of the window fixed: whether a word stands there. The words
  /// on the pad take no touch themselves, as a finger moves the pointer over them too.
  @ObservationIgnored var fixWord: ((CGPoint) -> Bool)?
  /// Whether the on-screen keyboard came only for the person to fix what they said, and goes again once that is sent or
  /// thrown away.
  @ObservationIgnored var keyboardLent = false
  /// Whether what the person says may still go to the Mac: they control it, or do again once its picture is back, with
  /// nothing over it that hides that Echo hears them, and its field isn't a password field.
  var takesSpeech: Bool {
    (controlling || controlReturns && !covered) && !secret
  }
  /// Whether the visit was told the stage wants the Mac's focus.
  @ObservationIgnored var focusWanted = false
  /// The turn of the Mac's focus last heard in this session; nil before the first.
  @ObservationIgnored var focusTurn: UInt8?
  /// Whether a pause now is the stage's own, as the person leaves Echo for a while, whose session first sees all that
  /// went to the Mac; any other finds the link silent, also while the scene is only inactive, as under Control Center.
  @ObservationIgnored var leaves = false
  /// Waits for iOS to go on with dictated words that are not final (``DictatedText/wait``); nil with none.
  @ObservationIgnored var dictationSettles: Task<Void, Never>?
  /// Waits for a dictation's last words once the keyboard is the person's again; nil while iOS listens, and with none
  /// to come.
  @ObservationIgnored var dictationEnds: Task<Void, Never>?
  /// The keyboard on the stage, the keys row's keys among its keys.
  @ObservationIgnored let keys: StageKeys
  /// Which of Switch Apps' Tab and Spotlight's Space are down on the Mac from here, so the menu greys out the command
  /// that would press its key again.
  private(set) var commandKeysDown: Set<UInt16> = []
  /// This device's clipboard, read inside a paste.
  @ObservationIgnored let clipboard: MobileClipboard
  /// The visit's input, while there is a visit.
  @ObservationIgnored private(set) var visit: VisitInput?

  // The Mac's one pointer, from a trackpad, a mouse or fingers.
  @ObservationIgnored var pointer = StagePointer()
  // What a trackpad's scroll is: the Mac's scroll, a system swipe or nothing, as it began.
  @ObservationIgnored var trackpadScroll = TrackpadScroll()
  // Reads the person's choices for the keys.
  @ObservationIgnored let choice: () -> KeyboardChoice
  // How fingers point, Trackpad mode's pointer and drag, and what the system swipes left open.
  @ObservationIgnored var touch = TouchInput()
  @ObservationIgnored private(set) var chrome: ViewerChromeState?
  /// Whether control comes back by itself once the picture does, as after a pause.
  var controlReturns: Bool {
    chrome?.controlReturns == true
  }
  /// Whether every key is the Mac's, over a paused picture too (``InputRoute/keysAreTheirs(_:covered:)``).
  var keysAreTheirs: Bool {
    InputRoute.keysAreTheirs(chrome, covered: covered)
  }
  /// The visit's chrome as it last settled the picture's room (``SettledChrome``), kept through a reconnect and
  /// dropped as the visit ends.
  private(set) var settled: ViewerChromeState?
  @ObservationIgnored private(set) var covered = false
  /// What waits while another of the Mac's displays is asked for and not yet shown.
  @ObservationIgnored private(set) var fence = DisplayFence()
  @ObservationIgnored private var keyHolders = StageKeyHolders()
  // The buttons whose press the visit let land nowhere, whose release, which still goes, the Mac takes for nothing.
  @ObservationIgnored private var refusedPresses: Set<UInt8> = []
  /// Whether the scroll under way began where the visit let it land nowhere: it never coasts.
  @ObservationIgnored private(set) var scrollRefused = false
  @ObservationIgnored private(set) var isActive = false
  // Whether the visit's input was last told this device holds the Mac: controlling, with the stage in front.
  @ObservationIgnored private var holding = false
  // The buttons whose press only ended Switch Apps, whose releases go nowhere.
  @ObservationIgnored var picking: Set<UInt8> = []
  // The buttons whose press went to the Mac, the only ones whose release goes: whether a click reaches the Mac is
  // settled as it is pressed, so one pressed while watching never lets a button up there once control begins.
  @ObservationIgnored var pressed: Set<UInt8> = []
  // Whether the fingers' stroke under way, or the last, stopped a coast as it landed, so its tap clicks nothing.
  @ObservationIgnored var braked = false
  // Whether the Pencil's squeeze under way may click, settled as it began; nil with none, or one told only as it ends.
  @ObservationIgnored var squeezeGoes: Bool?
  /// The modifiers the Mac holds down from here, as the visit's input alone keeps them: those of the last key sent,
  /// which the shared Mac gives what follows, after the remaps; none once the input brought what was held up there, by
  /// itself too.
  var macModifiers: Modifiers {
    visit?.modifiers ?? []
  }
  /// What the trackpad's strokes and coasts did, for a debug build's log.
  @ObservationIgnored var padMeasure = PadMeasure()
  /// One finger's stroke on Trackpad mode's pad, and what it does as it landed.
  @ObservationIgnored var oneFinger = OneFinger()
  @ObservationIgnored var padStroke = FingerStroke.pointer(Click.primary)
  /// Whether the pad's stroke under way landed as the lesson's practice, or just after it was done or skipped, as a
  /// finger back too late to keep dragging and the second of a quick two taps on Skip do: once the lesson ends, what it
  /// would still press or click goes nowhere.
  @ObservationIgnored var padPractised = false
  /// When a lesson was last done or skipped, on the input's own clock; nil before.
  @ObservationIgnored private(set) var lessonEndedAt: Duration?
  /// When the person last pressed a Take Control in the pad's place (``takenOnPad()``), on the input's own clock; nil
  /// before.
  @ObservationIgnored var tookOnPad: Duration?
  /// Whether the pad's stroke under way landed just after that press (``KeyRowLayout/settle``), so its tap may be the
  /// second of a quick two on the button, and clicks nothing.
  @ObservationIgnored var padSettles = false
  /// Where the Mac has Trackpad mode's pointer while a preview moves the drawn one; nil with none.
  @ObservationIgnored var previewFrom: TouchCursor?
  /// The primary button's life across the pad's strokes, and whether the drag lock is on for the stroke under way.
  @ObservationIgnored var padDrag = PadDrag() {
    didSet {
      if padLocked != padDrag.locked {
        padLocked = padDrag.locked
      }
      if padDrag.shown != oldValue.shown {
        for follower in followers.values {
          follower.padHeld()
        }
      }
    }
  }
  @ObservationIgnored var padLocks = false
  /// Where in the window the pad's stroke under way landed.
  @ObservationIgnored var padPoint: CGPoint?
  /// Whether the drag lock holds the pad's button down, which the pad says in words.
  private(set) var padLocked = false
  // Whoever follows the input, each by the object it is for, so one made again replaces the last.
  @ObservationIgnored private(set) var followers: [ObjectIdentifier: StageFollower] = [:]

  /// Creates the stage's input, with no visit.
  ///
  /// - Parameters:
  ///   - clipboard: This device's clipboard, read inside the stage's paste.
  ///   - choice: Reads the person's choices for the keys.
  ///   - clock: What key repeats and changes to dictated words are timed on.
  ///   - hardwareKeyboard: Whether a hardware keyboard is attached at first.
  ///   - hapticPlayer: What plays what the person feels; nothing unless given.
  ///   - playsHaptics: Whether what the person feels plays now; never unless given.
  init(
    clipboard: MobileClipboard,
    choice: @escaping () -> KeyboardChoice,
    clock: any Clock<Duration>,
    hardwareKeyboard: Bool = false,
    hapticPlayer: HapticPlayer = .none,
    playsHaptics: @escaping () -> Bool = { false }
  ) {
    self.clipboard = clipboard
    self.choice = choice
    self.hardwareKeyboard = hardwareKeyboard
    self.clock = clock
    elapsed = clock.elapsed()
    haptics = Haptics(now: elapsed, player: hapticPlayer, allowed: playsHaptics)
    keys = StageKeys(choice: choice, clock: clock)
    keys.rowShown = { [weak self] in
      self?.feel($0)
      self?.row = $0
    }
    // Each arrow sent ticks, a repeat too.
    keys.rowBeat = { [weak self] next in
      guard let self else {
        return
      }
      if next.count > beat.count {
        haptics.feel(.arrowStep)
      }
      beat.lit = next.lit
      beat.count = next.count
    }
    keys.sent = { [weak self] in
      self?.noted($0)
    }
    keys.commandKeysShown = { [weak self] in
      self?.commandKeysDown = $0
    }
  }

  isolated deinit {
    dictationSettles?.cancel()
    dictationEnds?.cancel()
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
    // A press that reached the stage while something covers the picture, before the stage let go of the keys, is
    // never known here: its up goes elsewhere, so a modifier it holds must never go down on the Mac once uncovered.
    guard !covered else {
      return true
    }
    // While the person talks to type, Return sends what they said and Escape throws it away; no key reaches the Mac.
    // Once they chose, the key is for after their words, which go first.
    settleTalk?()
    if let endTalk {
      lineTaken.insert(press.usage)
      if let end = TalkEnd(press) {
        endTalk(end)
      }
      return false
    }
    // While Switch Apps is held the row stays as it is, so the switcher keeps its ⌘, and a key goes to the Mac.
    let switching = keys.holdsSwitcher
    if !switching {
      note(.keyOrClick)
    }
    if !switching, lineEdits, LinePress.edits(press, shortcut: choice().shortcut) {
      lineKeys.insert(press.usage)
      return true
    }
    // ⌘Return while a line waits never reaches the Mac, where it would act on the document behind the line.
    if !switching, lineEdits, lineWaits, LinePress.insertsAndReturns(press, shortcut: choice().shortcut) {
      lineTaken.insert(press.usage)
      insertAndReturn()
      return false
    }
    let written = WrittenPress(press, shortcut: choice().shortcut)
    if let written, writesHere(written) {
      return writeHere(written, by: press.usage)
    }
    // A key straight to the Mac, as Tab, may move its focus from where waiting text was typed for.
    let code = HIDKeyCodes.code(press.usage)
    let isKey = code.map { !KeyCode.isModifier($0) } ?? false
    forgetTail(code.map(DictatedText.Gap.init(after:)) ?? .pause)
    if isKey {
      typedMayMove()
    }
    if controlling, !secret, !commands, let written {
      words.hold.typed(written.sent, at: elapsed())
    }
    let outcome = keys.began(press)
    // Over a paused picture no key goes to the Mac, so what it would have done isn't known.
    if !controlling, isKey, outcome != .toggle {
      words.hold.acts(at: elapsed())
    }
    if outcome == .toggle {
      events.toggle()
    }
    if outcome == .palette {
      events.palette()
    }
    if outcome == .watchingPaste, !keysAreTheirs {
      events.watchingPaste()
      return true
    }
    // A Tab moves the focus among Echo's own controls on an iPad, and a key that writes nothing may switch languages.
    if let written, !written.isTab, written.writing != .nothing {
      bounceControl()
    }
    guard outcome == .passOn else {
      return false
    }
    // Over a paused picture a key with ⌘ goes nowhere: passed on, ⌘[ would leave the Mac's page.
    let modifiers = ModifierKeys.modifiers(press.flags)
    return controlling || !keysAreTheirs || !modifiers.contains(.command)
  }

  /// A key came up on a view taking the keys, or its press was cancelled.
  ///
  /// - Returns: Whether it goes on to the system.
  func ended(_ press: KeyPress) -> Bool {
    // Everything held came up on the Mac as the picture was covered; an up then is none of the Mac's.
    guard !covered else {
      return true
    }
    guard lineKeys.remove(press.usage) == nil else {
      return true
    }
    guard lineTaken.remove(press.usage) == nil else {
      return false
    }
    return keys.ended(press) == .passOn
  }

  /// Takes control or gives it back, as the menu's item does: once for each press of the shortcut, however often the
  /// menu's key repeats while it is held.
  func toggleFromMenu() {
    if keys.menuToggles() {
      events.toggle()
    }
  }

  /// A visit begins, or carries on after a pause: its input goes through `input`.
  ///
  /// - Parameter input: The visit's input.
  func begin(_ input: VisitInput) {
    visit = input
    input.went = { [weak self, weak input] message in
      guard let self, let input, self.visit === input else {
        return
      }
      self.went(message)
    }
    chrome = nil
    holding = false
    route()
  }

  /// The visit ended: nothing goes to the Mac, and nothing typed waits for it.
  func end() {
    lastClick = nil
    clickAim.forget()
    chrome = nil
    settled = nil
    route()
    endTalk?(nil)
    visit = nil
    endTyping()
  }

  /// The visit as its window draws it now, which says whether the person controls.
  ///
  /// - Parameter chrome: Its chrome.
  func draw(_ chrome: ViewerChromeState) {
    self.chrome = chrome
    if SettledChrome.settles(chrome), chrome != settled {
      settled = chrome
    }
    route()
    judgeSilence()
    pauseTyping(chrome.dimmed)
    showTyped()
  }

  /// Whether something is over the picture, as the list of Macs, Settings or the saving mark's card.
  ///
  /// - Parameter covered: Whether it is.
  func cover(_ covered: Bool) {
    self.covered = covered
    route()
  }

  /// Whether a stage showing the pane has the keys (``StageFocus``), and whether it is in front, as it says while in a
  /// window. A stage keeps the keys while a menu's or a sheet's window of its own scene has the key window, but is not
  /// in front then, nor while another app beside it is the one in front. As no stage is in front any more, though
  /// control may go on, the hardware keys' ups and the pointer's releases go elsewhere: every button held comes up on
  /// the Mac where the pointer is, a coast ends, the stage's gestures under way are cut short, everything held on the
  /// keys comes up, and then the Mac is let go of, as the Mac's own window lets go as it stops being key, so what was
  /// copied there comes here.
  ///
  /// - Parameters:
  ///   - isKey: Whether it has them; nil once it has left its window.
  ///   - inFront: Whether its window is the key window in a scene that looks frontmost; as it has the keys unless said.
  ///   - picture: The picture's size, where a button held comes up.
  ///   - stage: The stage.
  func keyChanged(
    _ isKey: Bool?,
    inFront: Bool? = nil,
    in picture: CGSize = CGSize(width: 1, height: 1),
    for stage: AnyObject
  ) {
    let wasInFront = keyHolders.inFront
    keyHolders.report(ObjectIdentifier(stage), hasKeys: isKey, inFront: inFront)
    if wasInFront, !keyHolders.inFront {
      letGoOfPointer(in: picture)
      if takesKeys {
        releaseHeld()
      }
    }
    route()
  }

  /// Every button held comes up on the Mac where the pointer is and a coast ends there, the pad's drag, the tap that
  /// armed one and a press that only picked an app in the switcher are forgotten, and the views following the input
  /// cut short what their gestures have under way, though control goes on.
  ///
  /// - Parameter picture: The picture's size, or any: the pointer is kept as a share of it.
  func letGoOfPointer(in picture: CGSize = CGSize(width: 1, height: 1)) {
    for button in pressed.sorted() {
      release(button, at: pointerPoint(in: picture), in: picture)
    }
    picking = []
    if pointer.isCoasting {
      send(pointer.endCoast())
      measured { $0.coastEnded(.cut, at: elapsed()) }
    }
    forgetPad()
    for follower in followers.values {
      follower.cut()
    }
  }

  /// The on-screen keyboard went, as typing stopped: while controlling, everything held comes up on the Mac, a held
  /// Delete first. Control stopping has let it all go already, and the modifier keys a hardware keyboard holds are
  /// still followed for when control starts again.
  func keyboardWent() {
    guard controlling else {
      return
    }
    releaseHeld()
  }

  /// A keyboard of this app is going. Only while this stage types with its own on-screen keyboard, still up as far as
  /// the stage knows, does everything held come up, as ``keyboardWent()``; once typing stopped, its going let go
  /// already, and a press since, as the hardware key that hid it, is the person's own.
  func keyboardWillHide() {
    guard typing else {
      return
    }
    keyboardWent()
  }

  /// The stage's scene disconnected: everything held comes up on the Mac, as nothing here follows it any more.
  func sceneDisconnected() {
    releaseHeld()
  }

  /// Whether the stage's scene is active, in front and taking events.
  ///
  /// - Parameter isActive: Whether it is.
  func activeChanged(_ isActive: Bool) {
    self.isActive = isActive
    route()
  }

  /// The card of the Mac's windows opens as soon as input goes to the Mac: now, or as control just taken begins.
  func opensWindows() {
    guard controlling else {
      windowsWait = true
      return
    }
    toggleWindows()
  }

  /// Everything under way here stops, as control stopped: keys, repeats, remaps, buttons, a coast, and whatever those
  /// following the input have under way, as the views' gestures and glides. What is still being dictated is dropped
  /// too, but for a pause control comes back from, through which what is typed waits. The let go that frees what is
  /// held on the Mac follows at once, as the device stops holding it (``tellHold()``).
  func letGo() {
    // With ⌘ or ⌃ down the next key was to be a command's: typed over the pause that let them go, it is no text.
    if commands {
      words.hold.mayMove(at: elapsed(), begun: true)
    }
    // The keys stop first, so a held Delete ends with the let go alone, no up of its own after it.
    keys.stop()
    // A paste made since the last let go, as while the stage wasn't in front, is never pasted: a let go goes for it.
    // Through a pause control comes back from, transfers on their way go on.
    if visit?.controlStopped(returns: controlReturns) == true {
      noted(.letGo(LetGo()))
    }
    if pointer.isCoasting {
      measured { $0.coastEnded(.cut, at: elapsed()) }
    }
    if !controlReturns {
      typingEnds()
    }
    forgetTail(controlReturns ? .pause : .move)
    pointer.letGo()
    forgetPad()
    practice.letGo()
    picking = []
    pressed = []
    lineKeys = []
    lineTaken = []
    lineRowKeys = []
    squeezeGoes = squeezeGoes.map { _ in false }
    for follower in followers.values {
      follower.letGo()
    }
    fence.letGo()
  }

  /// Another of the Mac's displays is asked for: what lands at a place waits until it shows.
  func awaitDisplay() {
    fence.awaitDisplay()
  }

  /// The Mac shows the display asked for.
  func displayShown() {
    fence.displayShown()
  }

  /// The pane shows nothing any more: no display is awaited.
  func forgetDisplay() {
    fence = DisplayFence()
  }

  // Control stopped, and not for a pause it comes back from. What waits stays here, as where it goes may have changed
  // by the time control is taken again, and what is still being dictated is dropped.
  private func typingEnds() {
    typedMayMove()
    words.dropDictation()
  }

  // Tells whether the stage is in front in an active scene, as it changes, and the visit's input whether this device
  // holds the Mac: controlling, with the stage in front. As it stops, the input lets go of the Mac once, however many
  // of control, focus and the scene changed together (``LetGoRule``), and the let go is noted as one sent.
  private func tellHold() {
    let inFront = keyHolders.inFront && isActive
    if inFront != wasInFront {
      wasInFront = inFront
      events.frontChanged(inFront)
    }
    let holds = controlling && inFront
    guard holds != holding else {
      return
    }
    holding = holds
    if visit?.hold(holds) == true {
      noted(.letGo(LetGo()))
    }
  }

  /// UIKit made its paste, of a ⌘V or of its menu's Paste: what was copied here is read now, inside it, and goes for
  /// that ⌘V alone, text just ahead of it and files or a picture as a paste the Mac makes itself once they are there,
  /// as a Mac's; in Line it is written into the line instead. With nothing new copied the ⌘V goes as a Mac's does. A
  /// new copy that can't go sends nothing, not even the ⌘V, which would paste the Mac's older copy in its place, and
  /// ``StageEvents/pasteMissed`` says why.
  func paste() {
    // In Line a paste writes what was copied here into the line, which goes only as the person inserts it; not into a
    // password field, where nothing waits. A copy that can't be written says why, as in Live.
    if lineEdits {
      if case .missed(let miss) = pasteIntoLine() {
        events.pasteMissed(miss)
      }
      return
    }
    guard controlling, let visit, !keys.refusesPaste else {
      return
    }
    let read: PasteRead?
    switch clipboard.pasting() {
    case .success(let copy):
      read = copy
    case .failure(let miss):
      keys.refusePaste()
      events.pasteMissed(miss)
      return
    case nil:
      read = nil
    }
    guard let pasted = keys.paste() else {
      unread(read)
      return
    }
    send(read, to: visit, down: pasted.down, up: pasted.up)
    if pasted.up != nil {
      keys.row { $0.use(held: $1) }
    }
  }

  /// The row's Paste, which pastes what was copied here and nothing else: it is read now, in the person's tap, which
  /// iOS may ask them to allow, and goes to the Mac ahead of a plain ⌘V, then V's up, whatever the row has latched.
  /// When nothing of it may go, as nothing was copied, its app marked it private or the person didn't allow the read,
  /// nothing at all goes, and the latches stay: the Mac's own clipboard is pasted only when the person picks it
  /// (``pasteMacCopy()``). While a V is held on the keyboard nothing is read and nothing goes, so each V that went
  /// down comes up; nor the first time it is asked for after what a pause kept apart, unless in a password field: it
  /// was to follow that, as a password a name and a Tab, and would land where that never went.
  ///
  /// - Returns: Whether it pasted, or why not.
  @discardableResult
  func pasteFromRow() -> RowPaste {
    guard let visit, controlling else {
      return .watching
    }
    if lineEdits {
      return pasteIntoLine()
    }
    guard !keys.holdsV else {
      return .keyHeld
    }
    guard secret || !words.hold.joins else {
      forgetTail()
      words.hold.closes()
      return .afterKept
    }
    let read: PasteRead
    switch clipboard.pastingFromRow() {
    case .success(let copy): read = copy
    case .failure(let miss): return .missed(miss)
    }
    guard let pasted = keys.rowPaste() else {
      unread(read)
      return .watching
    }
    send(read, to: visit, down: pasted.down, up: pasted.up)
    return .pasted
  }

  /// Writes what was copied here into Line's line, line breaks and all, which never press Return; it goes only as the
  /// person inserts it, and counts as no paste on the Mac, so the next ⌘V in Live still sends it.
  ///
  /// - Returns: Whether it was written, or why not.
  @discardableResult
  func pasteIntoLine() -> RowPaste {
    switch clipboard.pastingIntoLine() {
    case .success(let copy):
      writeLine(copy.text)
      return .pasted
    case .failure(let miss):
      return .missed(miss)
    }
  }

  /// The person picked the Mac's own clipboard: a plain ⌘V goes, then V's up, and nothing here is read; nothing
  /// while a V is held on the keyboard.
  func pasteMacCopy() {
    guard let visit, controlling, let pasted = keys.rowPaste() else {
      return
    }
    forgetTail()
    visit.paste(nil, with: pasted.down)
    sent(down: pasted.down, up: pasted.up, to: visit)
  }

  // A paste's keys go to the Mac and are noted: text copied here ahead of V's down; files or a picture, which the ⌘V
  // takes as it reads and the Mac pastes, the V going nowhere; or with nothing new copied, the ⌘V as a Mac's goes; then
  // V's up when it goes now.
  // What was typed before can no longer be fixed on the Mac.
  private func send(_ read: PasteRead?, to visit: VisitInput, down: Key, up: Key?) {
    forgetTail()
    switch read {
    case .text(let copy): visit.paste(copy, number: clipboard.lastRead, with: down)
    case .transfer(let copy): visit.paste(down, copy: copy)
    case nil: visit.paste(down)
    }
    sent(down: down, up: up, to: visit)
  }

  // What a paste read whose V never went is read again by the next ⌘V.
  private func unread(_ read: PasteRead?) {
    if read != nil {
      clipboard.unread()
    }
  }

  // A paste's V went down on the Mac, its up after it when it goes now, and both are noted. As any key, it may move the
  // Mac's focus from where waiting text was typed for.
  private func sent(down: Key, up: Key?, to visit: VisitInput) {
    typedMayMove()
    noted(.key(down))
    if let up {
      visit.input(.key(up))
      noted(.key(up))
    }
  }

  // Whether input goes to the Mac, and whether the keys are taken, as the window, the scene, the visit and what is
  // over the picture stand now. Control stopping lets everything go, before anything else: its let go frees what is
  // held on the Mac, so nothing held comes up after it a second time.
  private func route() {
    let focus = WindowFocus(isKey: keyHolders.hasKeys && isActive)
    let wanted = InputRoute.isControlling(focus, chrome, covered: covered) && visit != nil
    // Not while covered, so a field over the picture keeps the keys; the menu's item still takes the shortcut then.
    let taking = !covered && InputRoute.caught(focus, chrome, systemShortcuts: false, covered: covered) != .nothing
    let wasTaking = takesKeys
    if wanted != controlling {
      controlling = wanted
      if wanted, let visit {
        keys.start(visit)
        if windowsWait {
          toggleWindows()
        }
      } else {
        letGo()
      }
      windowsWait = false
      for follower in followers.values {
        follower.controlChanged(wanted)
      }
      trackpadRoomChanged()
    }
    keyboardFollows(focus, taking: taking)
    // A pause that stopped control and now won't give it back, as the person chose to watch meanwhile, stops it for
    // good: what waited on its return is dropped, and the let go goes.
    if !controlling, !controlReturns {
      typingEnds()
      if visit?.owesLetGo == true, visit?.controlStopped() == true {
        noted(.letGo(LetGo()))
      }
    }
    tellHold()
    // Once no view on the stage takes the keys, their ups go elsewhere: which keys are held is no longer known.
    if !taking, wasTaking {
      releaseHeld()
    }
    if taking != takesKeys {
      takesKeys = taking
      for follower in followers.values {
        follower.keysChanged()
      }
    }
    askForFocus()
  }

  // The on-screen keyboard goes for good as control does, and for a moment while the person talks to type, looks
  // elsewhere or has something over the picture. It comes back only to a live picture, as a password typed before one
  // is dropped. A visit carried on after a pause has no chrome until it is drawn, so nothing says yet whether control
  // went.
  private func keyboardFollows(_ focus: WindowFocus, taking: Bool) {
    if let chrome, InputRoute.stopsForGood(focus, chrome) {
      keyboard = .away
    } else if typing, !taking || endTalk != nil {
      keyboard = .returns
    } else if controlling, endTalk == nil, keyboard == .returns {
      keyboard = .up
    }
  }

  // Everything held here comes up on the Mac by the one path, as what held it is no longer followed: while
  // controlling, a held Delete's run ends, and each key, row key and latch held comes up; while not, what was held is
  // only forgotten, as control stopping let it go there already. The hardware keys that went into the line are
  // forgotten too, so a later press of one goes to the Mac whole, and so are the row's.
  private func releaseHeld() {
    lineKeys = []
    lineTaken = []
    lineRowKeys = []
    keys.forgetHeld()
  }

  /// A system action, from a gesture or More's key for it: it goes for the Mac to carry out its own way, after Switch
  /// Apps' ⌘ comes up; no latch goes with it, and none is used up. It may move the Mac's focus from where waiting text
  /// was typed for.
  func systemAction(_ action: SystemAction) {
    // Look Up looks where the pointer is, which waits with everything else that lands at a place.
    guard controlling, action != .lookUp || !fence.awaits else {
      return
    }
    forgetTail()
    typedMayMove()
    keys.row { $0.interrupt(held: $1) }
    send(.systemAction(SystemActionRequest(action)))
  }

  /// Something the Mac named, opened from the palette: as a system action, it goes with no latch and may move the Mac's
  /// focus from where waiting text was typed for.
  ///
  /// - Parameter thing: What to open.
  /// - Returns: Whether it went, as it does while the Mac is controlled.
  func open(_ thing: OpenThing) -> Bool {
    guard controlling else {
      return false
    }
    forgetTail()
    typedMayMove()
    keys.row { $0.interrupt(held: $1) }
    send(.open(thing))
    return true
  }

  /// A menu item that sends the Mac a key with ⌘, as Switch Apps and Spotlight
  /// (``StageKeys/sendCommand(_:)``), which may move the Mac's focus from where waiting text was typed for.
  ///
  /// - Parameter code: The key.
  func sendCommand(_ code: UInt16) {
    guard controlling else {
      return
    }
    forgetTail()
    typedMayMove()
    keys.sendCommand(code)
  }

  /// One of the Mac's commands, from the panel over the pad or the menu (``StageKeys/run(_:)``), which may move the
  /// Mac's focus from where waiting text was typed for. One that edits text does nothing while Line owns the edits.
  ///
  /// - Parameter command: The command.
  func run(_ command: MacCommand) {
    guard controlling, !(lineEdits && MacCommandKeys.editsText(command)) else {
      return
    }
    forgetTail()
    typedMayMove()
    keys.run(command)
  }

  /// The trackpad's lesson begins by itself at its first step, unless one runs already.
  func startLesson() {
    if lesson == nil {
      beginLesson(asked: false)
    }
  }

  /// The trackpad's lesson from its first step, from Play the Trackpad Lesson: one under way starts over, and with none
  /// one begins, whatever the person last used, which shows as the trackpad next takes fingers.
  func lessonAgain() {
    beginLesson(asked: true)
  }

  private func beginLesson(asked: Bool) {
    lesson = TrackpadLesson(at: elapsed(), asked: asked)
    lessonEnded = false
  }

  /// The rest of the trackpad's lesson is skipped.
  func skipLesson() {
    guard lesson != nil else {
      return
    }
    lesson = nil
    lessonOver()
  }

  /// A trackpad or a mouse clicked: a lesson that began by itself goes, as it is for fingers, and isn't done, so it
  /// begins again as a finger next uses the trackpad. One the person asked for stays.
  func leaveLesson() {
    guard lesson?.asked == false else {
      return
    }
    lesson = nil
    practiceEnded()
  }

  /// Whether the lesson stands on the trackpad, to be practised whenever that takes fingers.
  var lessonStands: Bool {
    lessonStep != nil && roomIsTrackpad
  }

  /// Whether the lesson is practised now: while it runs and the trackpad takes fingers, where it shows.
  var practising: Bool {
    controlling && lessonStands
  }

  /// Whether what `input` does now is the lesson's practice, which stays here: a finger's or the Pencil's, never a
  /// trackpad's or a mouse's, whose pointer always reaches the Mac.
  ///
  /// - Parameter input: What does it.
  /// - Returns: Whether it is practice.
  func practises(_ input: LastInput) -> Bool {
    practising && input == .touch
  }

  // Fingers' scroll began: whether it is practice, which leaves the keys row as it is to its end, as the rest of it
  // and its coast are.
  func practisesScroll() -> Bool {
    practice.scrollBegan(practising: practising)
    return practising
  }

  // Whether the scroll gesture under way began as practice.
  var scrollIsPractice: Bool {
    practice.scrollsAsPractice
  }

  // The person did something on the trackpad, which may pass the lesson's step; only while it shows.
  func practised(_ done: (inout TrackpadLesson, Duration) -> Bool) {
    guard practising, var lesson else {
      return
    }
    let passed = done(&lesson, elapsed())
    guard passed else {
      self.lesson = lesson
      return
    }
    haptics.feel(.lessonStep)
    self.lesson = lesson.isDone ? nil : lesson
    if lesson.isDone {
      lessonOver()
    }
  }

  /// The drag the pad held was cut short with no drop told: a lesson past the drag's start goes back to it.
  func lessonDragCut() {
    _ = lesson?.dropped(byHand: false, at: elapsed())
  }

  // A picture one point each way, in which a place on it is its own share of the display.
  private static let unit = CGSize(width: 1, height: 1)

  // The lesson ended, done or skipped.
  private func lessonOver() {
    lessonEnded = true
    lessonEndedAt = elapsed()
    practiceEnded()
  }

  // No lesson runs any more: a drag it practised that no finger carries is dropped, as the Mac never had it, no press
  // or tap it practised counts with the next click or arms the next drag, and where practice moved the pointer, which
  // never moved the Mac's, the Mac's goes where it is drawn; a practised press still held sends it there as it comes
  // up.
  private func practiceEnded() {
    if practice.holds, padDrag.press == nil, padDrag.letGo() {
      holdLifted(Click.primary, in: Self.unit, felt: false)
    }
    pointer.startOver()
    padDrag.disarm()
    if practice.pointerToTell() {
      send(pointer.move(to: touch.cursor.place, in: Self.unit))
    }
  }

  // The trackpad came to take fingers, or stopped, as control or the way to point changed: a lesson coming back into
  // sight stands its step again before what is done counts.
  private func trackpadRoomChanged() {
    if padIsLive {
      lesson?.shown(at: elapsed())
    }
  }

  // What the person last used on the picture.
  func note(_ input: LastInput) {
    if lastInput != input {
      lastInput = input
    }
  }

  /// A message goes to the Mac, while controlling, after a held Delete's up unless it only moves the pointer, and none
  /// that lands at a place while another display is asked for and not yet shown (``DisplayFence``). Only one the visit
  /// lets go is noted as gone: after one that went nowhere, the Mac is told where the pointer is again before the next
  /// gesture acts there. A scroll's beginning counts as gone nowhere until it passes all of that, so one held back on
  /// the way never coasts.
  ///
  /// - Parameters:
  ///   - message: The message; nil sends nothing.
  ///   - input: What moved, clicked or scrolled; a finger unless said.
  /// - Returns: Whether it landed on the Mac.
  @discardableResult
  func send(_ message: InputMessage?, by input: LastInput = .touch) -> Bool {
    if let message, Self.beginsScroll(message) {
      scrollRefused = true
    }
    guard controlling, let message, practice.passes(message, practising: practises(input)),
      let message = fence.admit(message)
    else {
      return false
    }
    switch message {
    case .pointer: break
    default: keys.endDelete()
    }
    guard landed(message, went: visit?.input(message) == true) else {
      touch.pointerTold = false
      return false
    }
    noted(message)
    return true
  }

  // Whether a message is the fingers' scroll beginning.
  private static func beginsScroll(_ message: InputMessage) -> Bool {
    guard case .scroll(let scroll) = message else {
      return false
    }
    return scroll.phase == .began || scroll.phase == .mayBegin
  }

  // Whether a message the visit let go, or not, lands on the Mac: a release goes whatever the visit shows, but one
  // whose press went nowhere moves nothing there. A scroll that begins nowhere is kept from coasting.
  private func landed(_ message: InputMessage, went: Bool) -> Bool {
    switch message {
    case .click(let click) where click.down:
      if went {
        refusedPresses.remove(click.button)
      } else {
        refusedPresses.insert(click.button)
      }
      return went
    case .click(let click):
      return refusedPresses.remove(click.button) == nil && went
    case .scroll(let scroll) where scroll.phase == .began || scroll.phase == .mayBegin:
      scrollRefused = !went
      return went
    default:
      return went
    }
  }

  // A move or a click that went to the Mac, not one still waiting behind a ⌘V, places its pointer there.
  private func went(_ message: InputMessage) {
    switch message {
    case .pointer(let pointer): pointerPlace = PointerPlace(x: pointer.x, y: pointer.y)
    case .click(let click): pointerPlace = PointerPlace(x: click.x, y: click.y)
    default: break
    }
  }

  /// Everything that goes to the Mac comes here as it goes, from the pointer, the keys, the pastes and the typing, and
  /// the let go: Trackpad mode's pointer stays where the Mac's was sent, the system swipes forget what they left open,
  /// and what may move the Mac's focus or leave its field is kept in mind for a pause.
  func noted(_ message: InputMessage) {
    let cut = words.hold.passwordCut
    if message.mayMoveFocus(holding: macModifiers) {
      let isModifier = if case .key(let key) = message { KeyCode.isModifier(key.code) } else { false }
      words.hold.mayMove(at: elapsed(), begun: isModifier)
    } else if case .key(let key) = message, key.down {
      words.hold.pressed(key.code, with: key.modifiers, secret: secret, at: elapsed())
    } else if case .text = message {
      words.hold.went(secret: secret, at: elapsed())
    }
    if cut, !words.hold.passwordCut {
      showTyped()
    }
    // Anything going after a tap's click, a move, a key, a paste, a scroll or a press elsewhere, disarms its drag.
    padDrag.disarm()
    touch.noted(message)
    // The Mac's pointer went somewhere while the pad's finger previews a move: a withdraw goes back to there.
    if previewFrom != nil {
      switch message {
      case .pointer, .click: previewFrom = touch.cursor
      default: break
      }
    }
    switch message {
    case .pointer: break
    default:
      for follower in followers.values {
        follower.sent(message, macModifiers)
      }
    }
  }
}
