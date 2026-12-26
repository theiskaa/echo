import AppKit
import EchoFront
import EchoLink

/// Where a press on one of Echo's own controls came from: the person's own mouse, trackpad or keyboard on that window
/// just now, or anything else (an accessibility press, which runs with no event, or an event another process posted).
nonisolated enum PressOrigin: Equatable, Sendable {
  case person
  case elsewhere

  // A control's action runs while AppKit handles the click or key that made it, 7 ms after it in Atlas's helper; a
  // quarter second is far beyond that and short of a person's next click.
  static let fresh: TimeInterval = 0.25
  // A menu's item acts once the menu has faded: 352 and 354 ms after the click or key that chose it, on macOS 27.0.
  static let menuFresh: TimeInterval = 0.6
  private static let presses: Set<NSEvent.EventType> = [.leftMouseDown, .leftMouseUp, .keyDown, .keyUp]

  /// Where the press being answered now came from.
  ///
  /// - Parameter window: The window whose control was pressed.
  /// - Returns: The person, when AppKit is handling their own click or key in that window; else elsewhere.
  @MainActor
  static func now(in window: NSWindow) -> PressOrigin {
    now(within: fresh) { $0.window === window }
  }

  /// Where the choice of a menu's item being answered now came from.
  ///
  /// - Parameters:
  ///   - window: The window the menu opened over.
  ///   - opened: When a menu last opened, by the clock events are stamped with; nil when none is known to have.
  /// - Returns: The person, when the last thing AppKit handled is their own click on a menu, or Return, Enter or Space
  ///   in that window, pressed since the menu opened; else elsewhere.
  @MainActor
  static func now(inMenuOf window: NSWindow, openedAt opened: TimeInterval?) -> PressOrigin {
    now(within: menuFresh) { event in
      // Letting a key go while the menu fades is what AppKit handled last, so a key counts from when it went down.
      let pressed = event.type == .keyUp ? lastKeyDown : event.timestamp
      return choosesInMenu(
        sinceOpened: opened.map { pressed - $0 },
        onMenu: event.window?.level == .popUpMenu,
        inWindow: event.window === window,
        // Only a key's event has a key code: AppKit throws for another's.
        keyCode: event.type == .keyDown || event.type == .keyUp ? event.keyCode : nil
      )
    }
  }

  // When any key of the Mac's own keyboard last went down, by the clock events are stamped with: macOS doesn't say when
  // the one let go did. So the Space that opened the menu counts if it is let go only after another key went down.
  private static var lastKeyDown: TimeInterval {
    ProcessInfo.processInfo.systemUptime
      - CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: .keyDown)
  }

  /// Whether an event is one that chooses a menu's item: a click on the menu itself, or a key that chooses, which goes
  /// to the window the menu opened over. A click on that window isn't, nor is anything from before the menu opened, as
  /// the Space that opened it, or a click in another menu just before a program opened this one.
  ///
  /// - Parameters:
  ///   - sinceOpened: How long after the menu opened it was pressed, in seconds; nil when none is known to have opened.
  ///   - onMenu: Whether its window is a menu.
  ///   - inWindow: Whether its window is the one the menu opened over.
  ///   - keyCode: Its key; nil for a click.
  /// - Returns: Whether it chooses.
  static func choosesInMenu(
    sinceOpened: TimeInterval?,
    onMenu: Bool,
    inWindow: Bool,
    keyCode: UInt16?
  ) -> Bool {
    guard let sinceOpened, sinceOpened >= 0 else {
      return false
    }
    guard let keyCode else {
      return onMenu
    }
    return (onMenu || inWindow) && [KeyCode.returnKey, KeyCode.enter, KeyCode.space].contains(keyCode)
  }

  @MainActor
  private static func now(within limit: TimeInterval, isThere: (NSEvent) -> Bool) -> PressOrigin {
    let event = NSApplication.shared.currentEvent
    let quartz = event?.cgEvent
    let inWindow = event.map(isThere) ?? false
    let age = event.map { ProcessInfo.processInfo.systemUptime - $0.timestamp } ?? 0
    let tagged = quartz?.getIntegerValueField(.eventSourceUserData) == InputTag.value
    let poster = quartz?.getIntegerValueField(.eventSourceUnixProcessID)
    let relayed = poster.map(HumanRelay.posted(by:)) ?? false
    let origin = of(
      type: event?.type,
      inWindow: inWindow,
      age: age,
      within: limit,
      tagged: tagged,
      poster: poster,
      relayed: relayed
    )
    // What each press was judged on, so a press of the person's own that asks anyway can be told apart: no name, key or
    // place in it.
    let type = event.map { String(describing: $0.type.rawValue) } ?? "none"
    let posterText = poster.map(String.init) ?? "none"
    Log.input.notice(
      """
      A press on Echo's own control: event \(type, privacy: .public), in its window \(inWindow, privacy: .public), \
      \(Int(age * 1_000), privacy: .public) ms old, tagged \(tagged, privacy: .public), \
      posted by \(posterText, privacy: .public), relayed \(relayed, privacy: .public): \
      \(origin == .person ? "the person" : "elsewhere", privacy: .public)
      """
    )
    return origin
  }

  /// Where a press came from, by the event AppKit is handling as it runs.
  ///
  /// - Parameters:
  ///   - type: The event's type; nil without one, as for an accessibility press.
  ///   - inWindow: Whether it is in the window whose control was pressed, or chose an item of its menu.
  ///   - age: How long ago it happened, in seconds.
  ///   - limit: The longest ago it may have.
  ///   - tagged: Whether it carries Echo's tag, as one Echo posted for a viewer.
  ///   - poster: The process that posted it, which macOS writes over whatever the poster set: 0 for the window server,
  ///     and so for the Mac's own keyboard, mouse and trackpad; nil without a Quartz event.
  ///   - relayed: Whether that process is one of Apple's relays of a person's input, as ``HumanRelay`` says: Screen
  ///     Sharing, Remote Desktop or Universal Control, posting what the person does elsewhere.
  /// - Returns: The person only for a fresh click or key of their own in that window, made here or relayed by Apple.
  static func of(
    type: NSEvent.EventType?,
    inWindow: Bool,
    age: TimeInterval,
    within limit: TimeInterval = fresh,
    tagged: Bool,
    poster: Int64?,
    relayed: Bool
  ) -> PressOrigin {
    guard let type, presses.contains(type), inWindow, age >= 0, age <= limit, !tagged, let poster,
      poster == 0 || relayed
    else {
      return .elsewhere
    }
    return .person
  }
}
