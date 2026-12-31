/// A key on the keys row, whatever it shows: the keys a touch screen lacks, as a Mac's keyboard has them at its edges.
public enum KeyRowKey: Hashable, Sendable {
  /// Escape.
  case escape
  /// Tab.
  case tab
  /// Space.
  case space
  /// Return.
  case returnKey
  /// Delete, which deletes back.
  case delete
  /// Control, which latches.
  case control
  /// Option, which latches.
  case option
  /// Command, which latches.
  case command
  /// Shift, which latches.
  case shift
  /// The left arrow.
  case left
  /// The right arrow.
  case right
  /// The up arrow.
  case up
  /// The down arrow.
  case down
  /// The four arrows as one key, a joystick, pressed by sliding toward one.
  case arrows
  /// Pastes what was copied on this device, read as it is tapped.
  case paste
  /// Swaps the middle's keys for the shortcut keys, the person's favorites, or back.
  case more
  /// Shows or hides the on-screen keyboard.
  case keyboard
  /// Hears the person talk, and types what they say.
  case talk
  /// F1 to F19, by number.
  case function(Int)
  /// Forward Delete.
  case forwardDelete
  /// Home.
  case home
  /// End.
  case end
  /// Page Up.
  case pageUp
  /// Page Down.
  case pageDown
  /// Switches the Mac's apps, as ⌘Tab there.
  case switchApps
  /// Opens the card of the Mac's windows, or closes it.
  case windows
  /// Brings the Mac's window right behind the front one to the front.
  case lastWindow
  /// Opens the Mac's Spotlight, as ⌘Space there.
  case spotlight
  /// The Mac's Mission Control, as three fingers up.
  case missionControl
  /// The Mac's front app's windows, as three fingers down.
  case appWindows
  /// Shows the Mac's desktop.
  case showDesktop
  /// The Mac's Apps, every app on it.
  case apps
  /// The Mac's Notification Center, as two fingers in from the right edge.
  case notificationCenter
  /// The Mac's desktop on the left, as three fingers to the right.
  case desktopLeft
  /// The Mac's desktop on the right, as three fingers to the left.
  case desktopRight
  /// Looks up the word under the Mac's pointer, as a three-finger tap.
  case lookUp
  /// One of the person's own Mac shortcuts, by the id it is kept by.
  case shortcut(String)
  /// A letter, digit or punctuation key one of the person's own shortcuts holds, by the character it types with no
  /// modifier held: "b", "5", "/".
  case character(Character)
  /// One of the Mac's commands, as Undo, sent with its own keys alone.
  case macCommand(MacCommand)
  /// Opens the list of every key and command, after the shortcut keys.
  case allKeys
  /// Opens the editor where the person arranges the row's keys.
  case customize
  /// Opens the command palette, Actions, which sends nothing to the Mac.
  case palette

  /// Whether it is a modifier, which latches.
  public var isModifier: Bool {
    [.control, .option, .command, .shift].contains(self)
  }

  /// The keys that repeat while a finger holds them: the arrows, Delete, Forward Delete, Page Up and Page Down, which
  /// move through text.
  public static let repeating: [KeyRowKey] = [.left, .right, .up, .down, .delete, .forwardDelete, .pageUp, .pageDown]

  /// Whether it repeats while a finger holds it (``repeating``).
  public var repeats: Bool {
    Self.repeating.contains(self)
  }

  /// Whether a finger staying on it means it is held: a modifier, a key that repeats, and Switch Apps, held while a
  /// slide on the pad steps the Mac's switcher.
  public var holds: Bool {
    isModifier || repeats || self == .switchApps
  }

  /// Whether its press goes whole as the finger lifts, so a finger can rest on it to read its name: a command, a
  /// gesture of the Mac's trackpad, Spotlight and All Keys. A key of a keyboard goes down as the finger lands instead.
  public var pressesAtLift: Bool {
    switch self {
    case .macCommand, .spotlight, .missionControl, .appWindows, .showDesktop, .apps, .notificationCenter, .desktopLeft,
      .desktopRight, .lookUp, .allKeys:
      true
    default: false
    }
  }

  /// Whether a finger that slides off it takes its press back, as with any button: a key that acts as the finger lifts,
  /// Paste, Actions, Customize Keys, Windows, Last Window, the Keyboard key, those pressed at the lift
  /// (``pressesAtLift``) and a modifier, which the lift latches; but not ⌘ while the panel of the Mac's commands is
  /// open, as its finger slides to one. Any other key acted as the finger landed.
  ///
  /// - Parameter panel: Whether the panel of the Mac's commands is open.
  /// - Returns: Whether it does.
  public func takesBack(panel: Bool) -> Bool {
    switch self {
    case .command: !panel
    case .paste, .palette, .customize, .windows, .lastWindow, .keyboard, .control, .option, .shift: true
    default: pressesAtLift
    }
  }
}
