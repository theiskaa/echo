import AppKit
import EchoFront
import EchoUI
import EchoWire

/// Where the person's input goes while a visit shows: to the other Mac only while controlling with the window key and
/// on the Space on screen, the picture uncovered and this Mac at its screen; keys through the tap when system shortcuts
/// are on, and the key ups AppKit holds back while ⌘ is down. The modifier keys held as control starts go first, as
/// the other Mac never saw them go down, but for the control shortcut's own while its key is down, and anything held
/// is let go when it stops. A held key repeats at the other Mac's pace, not this Mac's, unless it is a command
/// (``KeyRepeat/repeats(_:from:)``): this Mac's own repeats never go.
final class PaneInput {
  private let picture: PictureView
  private let preferences: Preferences
  private let window: () -> NSWindow?
  private let onToggle: () -> Void
  private let controlChanged: () -> Void
  private let repeater: KeyRepeater
  private var input: VisitInput?
  private var chrome: ViewerChromeState?
  private var covered = false
  private var keyUps: Any?
  // The keys and modifier keys whose downs went to the other Mac and whose ups haven't.
  private var sentDown: Set<UInt16> = []
  // The modifier keys of the control shortcut that took control, still held here and never sent.
  private var withheld: Set<UInt16> = []
  // This Mac locked, asleep or switched to another user counts as the window not being key.
  private lazy var away = AwayWatch { [weak self] in
    self?.route()
  }
  // Another Space on screen counts as the window not being key, as macOS can keep it key meanwhile.
  private lazy var spaces = SpaceWatch { [weak self] in
    self?.route()
  }
  private lazy var keys = KeyCapture(isAllowed: catchesKeys) { [preferences] in
    preferences.controlShortcut
  } onKey: { [weak self] key, isPaste in
    self?.caught(key, isPaste: isPaste)
  } onToggle: { [weak self] in
    self?.onToggle()
  } onPalette: { [weak self] in
    self?.palette()
  } onLift: { [weak self] code in
    self?.repeater.lifted(code)
  } onForeign: { [weak self] key in
    self?.foreign(key)
  } onResume: { [weak self] in
    if self?.controlling == true {
      self?.letGo()
    }
  }
  private let catchesKeys: () -> Bool
  private let heldFlags: (CGEventSourceStateID) -> NSEvent.ModifierFlags

  /// Follows this Mac's own person at the window: while a viewer controls this Mac, input goes to the other Mac only
  /// from them (``ThirdMacRule``).
  let person: PersonWatch
  /// Whether input goes to the other Mac now (``InputRoute/isControlling(_:_:covered:)``).
  private(set) var controlling = false
  /// Told as a key that is the person typing goes to the other Mac, held or repeated: a character, or a key that moves
  /// through text or edits it, never a shortcut, nor a key or chord a Mac keeps for itself (``MacTyping``).
  var typed: () -> Void = {}
  /// Told as input starts or stops reaching the other Mac, after the window is.
  var routed: () -> Void = {}
  /// Whether something of Echo's is over the picture, so the keys are Echo's own. The window on its way into full
  /// screen or out of it has nothing over it, so a key then goes nowhere: not to the other Mac, nor to Echo's menus.
  var echoIsOver: () -> Bool = { false }
  /// Told on ⌃⌘K while every key goes to the other Mac, which opens the command palette.
  var palette: () -> Void = {}
  /// Whether input is held here while the command palette leaves and runs its row: the main window is key again
  /// before the row has changed what the visit shows, so control resumes, and what was copied here goes, only once it
  /// has.
  var held = false {
    didSet {
      if held != oldValue {
        route()
      }
    }
  }

  /// Whether a key or a modifier key whose down went to the other Mac is still down there: a command sent meanwhile
  /// would carry it, so none goes (``send(_:)``). Caps Lock switched on is no key held: it stays on with nothing
  /// pressed, and a command goes with it on, as a Mac's own ⌘Z undoes with Caps Lock on and leaves it on.
  var holdsKeys: Bool {
    !sentDown.subtracting([KeyCode.capsLock])
      .isEmpty
  }

  /// Creates the routing for `picture`.
  ///
  /// - Parameters:
  ///   - picture: The view the person's pointer, clicks, scrolls and keys are taken from.
  ///   - preferences: Whether system shortcuts go to the other Mac, and the control shortcut.
  ///   - window: The window the picture is in, asked whether it is key, once it is made.
  ///   - onToggle: Called on the control shortcut the tap caught, which takes control or gives it back.
  ///   - controlChanged: Called as control starts or stops reaching the other Mac.
  ///   - clock: What held keys' repeats are timed on.
  ///   - catchesKeys: Whether this Mac lets Echo catch keys before macOS acts on them: while Accessibility is on.
  ///   - heldFlags: The modifier flags held on this Mac now, with their device-dependent bits, by its own keyboard
  ///     alone or by anything that posts keys here too: ``heldHere(by:)`` in the app; a test gives its own, so the
  ///     keyboard of the Mac it runs on never reaches it.
  ///   - holdsButton: Whether this Mac's own mouse holds its button down, as what Echo posts for a viewer never does.
  init(
    picture: PictureView,
    preferences: Preferences,
    window: @escaping () -> NSWindow?,
    onToggle: @escaping () -> Void,
    controlChanged: @escaping () -> Void,
    clock: any Clock<Duration> = ContinuousClock(),
    catchesKeys: @escaping () -> Bool = { AXIsProcessTrusted() },
    heldFlags: @escaping (CGEventSourceStateID) -> NSEvent.ModifierFlags,
    holdsButton: @escaping () -> Bool = { CGEventSource.buttonState(.hidSystemState, button: .left) }
  ) {
    self.catchesKeys = catchesKeys
    self.heldFlags = heldFlags
    self.picture = picture
    self.preferences = preferences
    self.window = window
    self.onToggle = onToggle
    self.controlChanged = controlChanged
    repeater = KeyRepeater(clock: clock)
    person = PersonWatch(window: window, elapsed: clock.elapsed(), holdsButton: holdsButton)
    repeater.send = { [weak self] in
      self?.repeated($0)
    }
    picture.onKey = { [weak self] in
      self?.caught($0, isPaste: $1)
    }
    picture.onLift = { [weak self] in
      self?.repeater.lifted($0)
    }
    picture.keysAreTheirs = { [weak self] in
      self.map { InputRoute.keysAreTheirs($0.chrome, covered: $0.echoIsOver()) } ?? false
    }
    picture.mayTake = { [person] in
      person.mayTake(drag: $0)
    }
    person.isAway = { [weak self] in
      self?.away.isAway == true
    }
    person.changed = { [weak self] in
      self?.route()
    }
  }

  /// The modifier flags held on this Mac now, with their device-dependent bits.
  ///
  /// - Parameter source: By what: this Mac's own keyboard, or anything that posts keys here too.
  /// - Returns: The flags.
  static func heldHere(by source: CGEventSourceStateID) -> NSEvent.ModifierFlags {
    NSEvent.ModifierFlags(rawValue: UInt(CGEventSource.flagsState(source).rawValue))
  }

  /// Whether a held key repeats now, on the clock its repeats are timed on.
  var repeats: Bool {
    repeater.repeats
  }

  /// How a held key repeats: the other Mac's own, as it said.
  var pace: KeyRepeatPace {
    get { repeater.pace }
    set { repeater.pace = newValue }
  }

  /// A key the tap or the picture caught, sent only while control reaches the other Mac: the tap can outlast control
  /// for a moment, as when Accessibility is turned off or the window stops being key. The newest key held repeats
  /// until its up; the paste never does. A key's up goes only for a down that went, once, so one let go already, as
  /// the picture was covered, never comes up there twice; it carries the modifiers held there, whose downs went, so a
  /// modifier held here that never went down there doesn't stay on there after it.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - isPaste: Whether it is the ⌘V that pastes.
  func caught(_ key: Key, isPaste: Bool) {
    guard controlling, let input else {
      return
    }
    var key = key
    if key.down {
      sendWithheld(for: key, to: input)
      sentDown.insert(key.code)
      key = there(key)
    } else if sentDown.remove(key.code) == nil {
      withheld.remove(key.code)
      repeater.lifted(key.code)
      return
    } else if let up = Key(code: key.code, down: false, modifiers: heldThere(with: key.modifiers)) {
      key = up
    }
    if isPaste {
      repeater.stop()
      input.paste(key)
    } else {
      input.input(.key(key))
      repeater.note(key, repeats: KeyRepeat.repeats(key, from: .macKeyboard))
      tellTyping(key)
    }
  }

  /// One of the Mac's commands, chosen from the menu named for it: its keys go once, with its own modifiers alone,
  /// while control reaches the other Mac; never while a key that went there is still down, which would change it.
  ///
  /// - Parameter chord: The command's key and its modifiers.
  func send(_ chord: MacCommandKeys.Chord) {
    guard controlling, let input, !holdsKeys else {
      return
    }
    repeater.stop()
    // Caps Lock switched on there stays on after the command.
    let staying: Modifiers = sentDown.contains(KeyCode.capsLock) ? .capsLock : []
    for message in ChordMessages.messages(chord, staying: staying) {
      input.input(message)
    }
  }

  /// A key meant for another app's panel: it goes to the other Mac only as the up of a key whose down went there, so
  /// nothing stays down there; whatever is typed in the panel never goes, and stops the key held repeating there, as a
  /// newer key or another chord.
  ///
  /// - Parameter key: The key.
  func foreign(_ key: Key) {
    guard !key.down, sentDown.contains(key.code) else {
      if key.down || KeyCode.isModifier(key.code) {
        repeater.stop()
      }
      if !key.down {
        withheld.remove(key.code)
      }
      return
    }
    caught(key, isPaste: false)
  }

  /// A visit began: its input goes through `input`, and whether this Mac is at its screen is followed. No key held
  /// for a visit before it ever comes up on this one's Mac.
  ///
  /// - Parameter input: Where the visit's input goes.
  func begin(_ input: VisitInput) {
    self.input = input
    picture.input = input
    chrome = nil
    covered = false
    stopInput()
    repeater.stop()
    sentDown = []
    withheld = []
    let wasControlling = controlling
    controlling = false
    away.start()
    spaces.start()
    if wasControlling {
      controlChanged()
      routed()
    }
  }

  /// The visit ended: nothing goes to the other Mac, nothing of the visit is kept that could route input again or
  /// lift a key on the next one, and nothing is followed any more.
  func end() {
    stopInput()
    repeater.stop()
    sentDown = []
    withheld = []
    keys.stop()
    away.stop()
    spaces.stop()
    let wasControlling = controlling
    controlling = false
    chrome = nil
    input = nil
    picture.input = nil
    picture.controlChosen = false
    if wasControlling {
      controlChanged()
      routed()
    }
  }

  /// Routes input as the visit shows now.
  ///
  /// - Parameters:
  ///   - chrome: What the visit shows.
  ///   - covered: Whether the sidebar or the switch prompt is over the picture, or the window is changing Space.
  func route(_ chrome: ViewerChromeState, covered: Bool) {
    self.chrome = chrome
    self.covered = covered
    picture.controlChosen = chrome.chosen == .controlling
    route()
  }

  /// Routes input again, as the window became key or stopped being key, or another Space came on screen. Without a
  /// visit nothing goes and nothing is caught.
  func route() {
    person.keysMoved()
    let wanted = InputRoute.isControlling(focus, chrome, covered: covered || held)
    defer { catchKeys() }
    guard wanted != controlling else {
      // Control that stopped for a moment, as the picture paused, stops for good as the person chooses to watch or this
      // Mac locks: the let go that waited behind files goes now, and they are dropped.
      if !wanted, input?.owesLetGo == true, InputRoute.stopsForGood(focus, chrome) {
        input?.hold(false, forGood: true)
      }
      return
    }
    controlling = wanted
    if wanted, let input {
      let window = window()
      window?.makeFirstResponder(picture)
      picture.isTakingInput = true
      input.hold(true)
      input.arrive()
      // The control shortcut taking control, its key still down, keeps its own modifiers here, so the way in sends
      // nothing of it, until a key they modify goes.
      let own = keys.holdsShortcut || picture.holdsShortcut ? preferences.controlShortcut.modifiers : []
      // A viewer controlling this Mac holds modifiers here too, which are none of this Mac's own person's.
      let held = InputMapping.held(heldFlags(person.rule.isViewed ? .hidSystemState : .combinedSessionState))
      let kept = held.filter { key in
        let modifier = InputMapping.modifiers(of: [key.code])
        return !modifier.isDisjoint(with: own)
      }
      withheld = Set(kept.map(\.code))
      for key in held where !withheld.contains(key.code) {
        sentDown.insert(key.code)
        input.input(.key(there(key)))
      }
      keyUps = NSEvent.addLocalMonitorForEvents(matching: .keyUp) { [weak self] event in
        guard let self, let window = self.window(), event.window === window, event.modifierFlags.contains(.command)
        else {
          return event
        }
        self.picture.keyUpWithCommand(event)
        return nil
      }
    } else {
      stopInput()
      stopHolding()
    }
    controlChanged()
    routed()
  }

  // Changing what the tap catches keeps the tap; it goes only when nothing is caught, or the visit ends.
  private func catchKeys() {
    switch InputRoute.caught(focus, chrome, systemShortcuts: preferences.systemShortcuts, covered: covered || held) {
    case .everything:
      keys.start(everything: true)
    case .toggle:
      keys.start(everything: false)
    case .nothing:
      keys.stop()
    }
  }

  // The window's focus as AppKit and this Mac have it now.
  private var focus: WindowFocus {
    let window = window()
    return WindowFocus(
      isKey: window?.isKeyWindow == true,
      isOnActiveSpace: window?.isOnActiveSpace == true,
      isAway: away.isAway,
      rule: person.rule
    )
  }

  private func stopInput() {
    picture.isTakingInput = false
    if let keyUps {
      NSEvent.removeMonitor(keyUps)
    }
    keyUps = nil
  }

  // Lets go of anything held on the other Mac, and nothing repeats any more, as the tap comes back on after macOS
  // turned it off, as the ups of keys held may have gone to this Mac meanwhile: the let go goes at once, control going
  // on.
  private func letGo() {
    forgetHeld()
    input?.input(.letGo(LetGo()))
  }

  // Control stopped: nothing repeats, and the visit's input lets go of the other Mac as this Mac stops holding it, at
  // once when it stopped for good.
  private func stopHolding() {
    forgetHeld()
    input?.hold(false, forGood: InputRoute.stopsForGood(focus, chrome))
  }

  private func forgetHeld() {
    repeater.stop()
    sentDown = []
    withheld = []
  }

  // A key going down with a modifier the control shortcut held back: that modifier's key goes down first, so it comes
  // up there after the key, as on a keyboard.
  private func sendWithheld(for key: Key, to input: VisitInput) {
    guard !withheld.isEmpty, !KeyCode.isModifier(key.code) else {
      return
    }
    for code in withheld.sorted() where key.modifiers.isSuperset(of: InputMapping.modifiers(of: [code])) {
      withheld.remove(code)
      if let down = Key(code: code, down: true, modifiers: key.modifiers) {
        sentDown.insert(code)
        input.input(.key(down))
      }
    }
  }

  // A key going down as the other Mac has it: without the modifiers only withheld keys hold, held here alone.
  private func there(_ key: Key) -> Key {
    let hereOnly = InputMapping.modifiers(of: withheld)
      .subtracting(InputMapping.modifiers(of: sentDown))
    return Key(code: key.code, down: key.down, modifiers: key.modifiers.subtracting(hereOnly)) ?? key
  }

  // The modifiers held on the other Mac, by the modifier keys whose downs went there; Caps Lock and Fn, which are no
  // key held, as `flags` has them.
  private func heldThere(with flags: Modifiers) -> Modifiers {
    InputMapping.modifiers(of: sentDown)
      .union(flags.intersection([.capsLock, .function]))
  }

  // A held key's repeat goes, while control still reaches the other Mac.
  private func repeated(_ key: Key) {
    guard controlling else {
      return
    }
    // A key whose up went there, as a let go waited behind files, repeats no more.
    guard input?.repeated(key) == true else {
      repeater.stop()
      return
    }
    tellTyping(key)
  }

  // A key that went is told where it is the person typing.
  private func tellTyping(_ key: Key) {
    if MacTyping.isTyping(key) {
      typed()
    }
  }
}
