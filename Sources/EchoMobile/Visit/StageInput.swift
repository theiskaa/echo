import CoreGraphics
import EchoFront
import EchoUI
import EchoWire

/// Where the person's keys, clicks and scrolls on the stage go: to the Mac only while controlling, with the stage's
/// window key, its scene active, a live picture, and nothing over it (``InputRoute``). While a visit could be
/// controlled, a view on the stage takes the keys, watching too, so the control shortcut is caught and the modifier
/// keys held are known (``StageKeys``). Everything held is let go in one place, ``letGo()``, as control stops for any
/// reason: the keys held and repeating, a remap, the buttons held, a coast, and, through ``stopped``, whatever the
/// views on the stage have under way.
final class StageInput {
  /// The keys, which any view taking them hands its presses to.
  let keys: StageKeys
  /// Whether input goes to the Mac now.
  private(set) var controlling = false
  /// Whether a view on the stage takes the keys now: while a visit with a picture could be controlled, or control
  /// comes back with a paused one, and nothing is over it.
  private(set) var takesKeys = false
  /// Called as control starts or stops.
  var controlChanged: (Bool) -> Void = { _ in }
  /// Called as a view on the stage starts or stops taking the keys.
  var keysChanged: (Bool) -> Void = { _ in }
  /// Called on a let go: what the views on the stage have under way stops, such as a gesture or a coast.
  var stopped: () -> Void = {}
  /// Takes control or gives it back, as the control shortcut does.
  var toggle: () -> Void = {}
  /// Called on a click while watching, so Control bounces.
  var watched: () -> Void = {}
  /// Reads the control shortcut.
  var shortcut: () -> ControlShortcut = { .mobileStandard }
  /// Reads whether ⌥Tab and ⌥Space go as ⌘Tab and ⌘Space.
  var remaps: () -> Bool = { true }

  private let clipboard: MobileClipboard
  private var pointer = StagePointer()
  private var visit: ViewerInput?
  private var chrome: ViewerChromeState?
  private var covered = false
  private var isKey = false
  private var isActive = false

  /// Creates the stage's input, with no visit.
  ///
  /// - Parameters:
  ///   - clipboard: This device's clipboard, read inside the stage's paste.
  ///   - clock: What key repeats are timed on; the real clock unless a test says otherwise.
  init(clipboard: MobileClipboard, clock: any Clock<Duration> = ContinuousClock()) {
    self.clipboard = clipboard
    // The keys are made before this input is whole, so what they call finds it once it is.
    weak var owner: StageInput?
    keys = StageKeys(
      shortcut: { owner?.shortcut() ?? .mobileStandard },
      remaps: { owner?.remaps() ?? true },
      clock: clock,
      toggle: { owner?.toggle() }
    )
    owner = self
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
  /// and the views' own gestures and glides.
  func letGo() {
    keys.stop()
    pointer.letGo()
    stopped()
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
      watched()
      return
    }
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
    guard controlling else {
      return
    }
    send(pointer.release(button, at: point, in: picture))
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
    for message in pointer.scroll(translation, phase: phase) {
      send(message)
    }
  }

  /// A mouse wheel stepped.
  ///
  /// - Parameter translation: The movement, in points.
  func wheel(_ translation: CGPoint) {
    guard controlling else {
      return
    }
    for message in pointer.wheel(translation, pointsPerNotch: nil) {
      send(message)
    }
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
    guard let keys = keys.paste(), let visit else {
      return
    }
    clipboard.pasting()
    visit.paste(keys.down)
    if let up = keys.up {
      visit.input(.key(up))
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
      controlChanged(wanted)
    }
    if taking != takesKeys {
      takesKeys = taking
      keysChanged(taking)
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
