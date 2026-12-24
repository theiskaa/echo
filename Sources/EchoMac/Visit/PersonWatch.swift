import AppKit
import EchoFront
import EchoLink

/// Follows this Mac's own person coming to the picture's window and leaving it, for ``ThirdMacRule``: for as long as
/// Echo runs, as they may be at it before a viewer comes. The command palette, a sheet or a popover over the window is
/// part of it. What the person does is told by the guard that drops what a viewer posts (``PostedInputGuard``).
final class PersonWatch: NSObject {
  // Where the keys are: at the window or a panel over it, in another of Echo's windows, or in another app.
  private enum Keys {
    case window
    case echo
    case elsewhere
  }

  /// What may go on with the Mac shown, as the window and the viewer stand now.
  private(set) var rule = ThirdMacRule()
  /// Told as whether input may go on to the Mac shown changed.
  var changed: () -> Void = {}
  /// Told as the person came to the window or left it, and as a viewer came or went, which whether the picture may
  /// show hangs on.
  var moved: () -> Void = {}
  /// Whether this Mac is locked, asleep or switched to another user: the window has nobody then, though it stays key.
  var isAway: () -> Bool = { false }
  /// Whether the window is on its way into full screen or out of it: macOS moves it to another Space and may take its
  /// keys for a moment, so whether the person left it is told only once it has landed.
  var isOnItsWay = false {
    didSet {
      if !isOnItsWay {
        keysMoved()
      }
    }
  }
  private let window: () -> NSWindow?
  private let elapsed: () -> Duration
  private let echoHasKeys: () -> Bool
  private let holdsButton: () -> Bool
  // The viewer that controls this Mac, as last told.
  private var viewer: KeyHash?
  // Whether the end of this turn is waited for.
  private var settles = false

  /// Creates the watch, watching.
  ///
  /// - Parameters:
  ///   - window: The picture's window, once it is made.
  ///   - elapsed: The time now, on any clock.
  ///   - holdsButton: Whether this Mac's own mouse holds its button down, as what Echo posts for a viewer never does.
  ///   - center: Where AppKit says a window took the keys or gave them up.
  ///   - echoHasKeys: Whether any of Echo's windows has the keys.
  init(
    window: @escaping () -> NSWindow?,
    elapsed: @escaping () -> Duration,
    holdsButton: @escaping () -> Bool,
    center: NotificationCenter = .default,
    echoHasKeys: @escaping () -> Bool = { NSApplication.shared.keyWindow != nil }
  ) {
    self.window = window
    self.elapsed = elapsed
    self.echoHasKeys = echoHasKeys
    self.holdsButton = holdsButton
    super.init()
    for name in [NSWindow.didBecomeKeyNotification, NSWindow.didResignKeyNotification] {
      center.addObserver(self, selector: #selector(noticed), name: name, object: nil)
    }
  }

  /// Which viewer controls this Mac, said again whenever anything about sharing changes: it is news only as another one
  /// comes, or none is left.
  ///
  /// - Parameter key: Its key; nil while none does.
  func viewed(by key: KeyHash?) {
    guard key != viewer else {
      return
    }
    viewer = key
    tell { $0.viewer(controls: key != nil, heldHere: holdsButton) }
  }

  /// The window may have the keys now, or not any more: AppKit says so of each of Echo's windows, but not as another
  /// Space comes on screen or this Mac is locked, which the picture's input follows while a visit shows.
  func keysMoved() {
    tell { _ in }
  }

  /// Something came to one of Echo's windows that Echo didn't post: the person's own doing, or no one's, as a pointer
  /// entering as a window comes under it. Once the person is at the window it is read no further.
  ///
  /// - Parameter event: What came.
  func came(_ event: NSEvent) {
    guard !rule.hasPerson, Self.isDoing(event) else {
      return
    }
    let atWindow = isAtWindow(event)
    let time = elapsed()
    tell { $0.acted(atWindow: atWindow, at: time) }
  }

  /// Whether what a drag over the picture carries may be dropped there (``ThirdMacRule/mayTake(drag:heldHere:)``).
  ///
  /// - Parameter number: The drag's own number.
  /// - Returns: Whether it may.
  func mayTake(drag number: Int) -> Bool {
    rule.mayTake(drag: number, heldHere: holdsButton)
  }

  @objc private func noticed(_ notification: Notification) {
    keysMoved()
  }

  // Each step finds the rule told where the keys are now, as between visits a Space comes and goes unseen.
  private func tell(_ step: (inout ThirdMacRule) -> Void) {
    let before = rule
    switch keys {
    case .window: rule.tookKeys(at: elapsed())
    case .echo: rule.lostKeys(inEcho: true)
    case .elsewhere: rule.lostKeys(inEcho: false)
    }
    step(&rule)
    if rule.mayControl != before.mayControl {
      changed()
    }
    if rule.hasPerson != before.hasPerson || rule.isViewed != before.isViewed {
      moved()
    }
    settle()
  }

  private func settle() {
    guard rule.isLeaving, !settles else {
      return
    }
    settles = true
    // Unstructured: a hop on the main actor that runs to its end on its own, once AppKit has done all of what it does
    // now: the palette takes the keys only after the window gave them up, both in one turn.
    Task { [weak self] in
      guard let self else {
        return
      }
      settles = false
      if !isOnItsWay {
        tell { $0.settled() }
      }
    }
  }

  // Where the keys are now: nowhere of Echo's while the window isn't on the Space on screen or this Mac isn't at its
  // screen, whatever AppKit says.
  private var keys: Keys {
    guard let window = window(), window.isOnActiveSpace, !isAway() else {
      return .elsewhere
    }
    guard !Self.any(of: window, { $0.isKeyWindow }) else {
      return .window
    }
    return echoHasKeys() ? .echo : .elsewhere
  }

  // Whether an event is at the window: in it, in a panel over it, or, in full screen, anywhere on its screen, as macOS
  // slides its title bar down in a window of its own there.
  private func isAtWindow(_ event: NSEvent) -> Bool {
    guard let window = window() else {
      return false
    }
    guard !Self.any(of: window, { $0 === event.window }) else {
      return true
    }
    let place = event.window?.convertPoint(toScreen: event.locationInWindow) ?? event.locationInWindow
    return window.styleMask.contains(.fullScreen) && window.frame.contains(place)
  }

  // Whether something holds for a window or for a panel over it: a sheet, or a child as the palette and a popover are.
  private static func any(of window: NSWindow, _ holds: (NSWindow) -> Bool) -> Bool {
    let panels = window.sheets + (window.childWindows ?? [])
    return holds(window) || panels.contains { any(of: $0, holds) }
  }

  // Whether an event is something the person did: a press, a key, a scroll, a pinch, or the pointer moved. Not the
  // modifiers told again, a move of no distance or the pointer entering, which macOS and AppKit send by themselves as a
  // window comes forward, whoever brought it. Nor what AppKit makes in Echo's own process, which says nothing of whose
  // it is: on macOS 27 each click on the menu bar's glyph, a viewer's too, comes to Echo again that way.
  private static func isDoing(_ event: NSEvent) -> Bool {
    // The process that posted it: none, 0, for what this Mac's own mouse and keyboard do.
    let poster = event.cgEvent?.getIntegerValueField(.eventSourceUnixProcessID) ?? 0
    guard poster != ProcessInfo.processInfo.processIdentifier else {
      return false
    }
    return switch event.type {
    case .leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp, .otherMouseDown, .otherMouseUp, .keyDown, .keyUp,
      .magnify, .smartMagnify, .rotate, .swipe:
      true
    case .scrollWheel:
      // Not another program's, as one that smooths scrolling posts its own in place of a viewer's too.
      poster == 0
    case .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged:
      // Another program, as Universal Control, may give a move no distance.
      event.deltaX != 0 || event.deltaY != 0 || poster != 0
    default:
      false
    }
  }
}
