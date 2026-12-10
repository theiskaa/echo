import CoreGraphics
import EchoFront
import EchoUI
import EchoWire
import Observation

/// Where the person's keys, clicks and scrolls on the stage go: to the Mac only while controlling, with the stage's
/// window key, its scene active, a live picture, and nothing over it (``InputRoute``). While a visit could be
/// controlled, a view on the stage takes the keys, watching too, so the control shortcut is caught and the modifier
/// keys held are known (``StageKeys``); any view taking them hands its presses here. Everything held is let go in one
/// place, ``letGo()``, as control stops for any reason: the keys held and repeating, a remap, the buttons held, a
/// coast, the keys row's latches and keys, and, through whoever follows the input (``StageFollower``), whatever they
/// have under way. The keys row's keys come here as the keyboard's do (``StageKeys``); its page turns here, every key
/// of it still down coming up as it does. What the row draws from, its latches and page, is observed.
@Observable
final class StageInput {
  /// Whether input goes to the Mac now: the one answer every part of the stage reads.
  private(set) var controlling = false
  /// Whether a view on the stage takes the keys now: while a visit with a picture could be controlled, or control
  /// comes back with a paused one, and nothing is over it.
  private(set) var takesKeys = false
  /// The keys row's modifiers as their keys draw them.
  private(set) var latches: [KeyRowKey: Latch] = [:]
  /// Which of the keys row's pages shows: 0 for the first.
  private(set) var page = 0
  /// How many pages the keys row has at its width.
  private(set) var pages = 1
  /// What the person last used on the picture, if anything yet, which says whether the keys row shows.
  private(set) var lastInput: KeyRowShows.Input?
  /// What the stage tells whoever runs its visits.
  @ObservationIgnored var events = StageEvents.none

  @ObservationIgnored private let keys: StageKeys
  @ObservationIgnored private let clipboard: MobileClipboard
  @ObservationIgnored private var pointer = StagePointer()
  @ObservationIgnored private var visit: ViewerInput?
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
  ///   - shortcut: Reads the control shortcut.
  ///   - remaps: Reads whether ⌥Tab and ⌥Space go as ⌘Tab and ⌘Space.
  ///   - clock: What key repeats are timed on.
  init(
    clipboard: MobileClipboard,
    shortcut: @escaping () -> ControlShortcut,
    remaps: @escaping () -> Bool,
    clock: any Clock<Duration>
  ) {
    self.clipboard = clipboard
    keys = StageKeys(shortcut: shortcut, remaps: remaps, clock: clock)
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
    let outcome = keys.began(press)
    publish()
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
    let outcome = keys.ended(press)
    publish()
    return outcome == .passOn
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
    keys.sendCommand(code)
    publish()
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
    publish()
    for follower in followers.values {
      follower.letGo()
    }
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

  /// A button went down. While watching, Control bounces instead.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire.
  ///   - point: Where the pointer is, in the picture's own points.
  ///   - picture: The picture's size.
  ///   - time: When it went down.
  func press(_ button: UInt8, at point: CGPoint, in picture: CGSize, time: Duration) {
    guard controlling else {
      events.watchingInput()
      return
    }
    note(.keyOrClick)
    defer { publish() }
    // While Switch Apps from the keys row holds ⌘, a click picks the app under the pointer: the pointer goes there and
    // ⌘ comes up, and no click goes, which would land as a ⌘-click on whatever is under the switcher.
    if keys.isSwitching {
      send(pointer.move(to: point, in: picture))
      keys.endSwitch()
      picking.insert(button)
      return
    }
    keys.interrupted()
    for message in pointer.press(button, at: point, in: picture, time: time) {
      send(message)
    }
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
    keys.used()
    publish()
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
      keys.interrupted()
    }
    for message in pointer.scroll(translation, phase: phase) {
      send(message)
    }
    if phase == .ended || phase == .cancelled {
      keys.used()
    }
    publish()
  }

  /// A mouse wheel stepped.
  ///
  /// - Parameter translation: The movement, in points.
  func wheel(_ translation: CGPoint) {
    guard controlling else {
      return
    }
    keys.interrupted()
    for message in pointer.wheel(translation, pointsPerNotch: nil) {
      send(message)
    }
    keys.used()
    publish()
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
      keys.used()
      publish()
    }
  }

  /// A finger landed on a key of the keys row: it goes down, or, on More, the next page shows.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - time: When, on the stage's clock.
  func rowPress(_ key: KeyRowKey, at time: Duration) {
    guard key != .more else {
      turnPage()
      return
    }
    row(keys.rowPressed(key, at: time))
  }

  /// The finger on a key of the keys row lifted, or its press ended without a lift: it comes up.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - time: When, on the stage's clock.
  func rowLift(_ key: KeyRowKey, at time: Duration) {
    row(keys.rowLifted(key, at: time))
  }

  /// The finger on the keys row's arrow pad slid.
  ///
  /// - Parameter translation: How far it is from where it landed.
  func rowSlide(_ translation: CGSize) {
    row(keys.rowSlid(translation))
  }

  /// VoiceOver, Full Keyboard Access or Switch Control pressed a key of the keys row.
  ///
  /// - Parameter key: The key.
  func rowActivate(_ key: KeyRowKey) {
    guard key != .more else {
      turnPage()
      return
    }
    row(keys.rowActivated(key))
  }

  /// The keys row's Paste read `text` from this device's clipboard, as the person tapped the system's own paste button:
  /// the text goes to the Mac ahead of ⌘V with the latched modifiers, as the stage's own paste sends it, then V's up,
  /// then the modifiers held once come up, each waiting behind the paste being read.
  ///
  /// - Parameter text: The text.
  func rowPaste(_ text: String) {
    guard controlling, let visit, let pasted = keys.rowPaste() else {
      return
    }
    clipboard.pasting(text)
    visit.paste(pasted.down)
    visit.input(.key(pasted.up))
    keys.used()
    publish()
  }

  /// The keys row laid its keys out on `pages` pages at its width: the page shown stays if it still is one, and every
  /// key of the row still down comes up, as the keys moved.
  ///
  /// - Parameter pages: How many.
  func fitted(_ pages: Int) {
    guard pages != self.pages else {
      return
    }
    self.pages = pages
    if page >= pages {
      page = 0
    }
    keys.rowPaged()
    publish()
  }

  /// The keys row hid: every key it holds comes up, its latches and Switch Apps' ⌘ too, and it shows its first page
  /// when it comes back.
  func rowHidden() {
    keys.rowHidden()
    page = 0
    publish()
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

  // More: the row's next page, and from the last back to the first, every key of it still down coming up.
  private func turnPage() {
    guard controlling else {
      return
    }
    page = (page + 1) % max(pages, 1)
    keys.rowPaged()
    publish()
  }

  // What a key of the row did: the control shortcut, typed on the row, takes control or gives it back.
  private func row(_ outcome: StageKeys.Outcome) {
    publish()
    if outcome == .toggle {
      events.toggle()
    }
  }

  // What the person last used on the picture.
  private func note(_ input: KeyRowShows.Input) {
    if lastInput != input {
      lastInput = input
    }
  }

  // The keys row's latches, as observed, when they changed.
  private func publish() {
    let latches = keys.latches
    if latches != self.latches {
      self.latches = latches
    }
  }

  private func send(_ message: InputMessage?) {
    guard controlling, let message else {
      return
    }
    #if DEBUG
      if case .click(let click) = message {
        StageTrace.write("sent button \(click.button) \(click.down ? "down" : "up") count \(click.count)")
      }
    #endif
    visit?.input(message)
  }
}
