import EchoWire

/// What iPadOS does to a press before Echo sees it, undone, and which presses stay the iPad's.
nonisolated enum PressRules {
  // The period key's usage: iPadOS gives ⌘. on it as a bare Escape, with no modifier.
  private static let period = 0x37
  // The paste's action, the one of the system's that a view taking the keys answers while controlling.
  private static let paste = "paste:"
  // The system's own actions that its menu items and key commands send along the responder chain: editing, the
  // selection, text styles and alignment, finding, undoing, and the file items, as `UIResponderStandardEditActions`
  // and the system's menus have them. Echo's own menu items send actions of their own, which aren't among them.
  private static let systemActions: Set<String> = [
    "cut:", "copy:", "paste:", "pasteAndMatchStyle:", "pasteAndGo:", "pasteAndSearch:", "select:", "selectAll:",
    "delete:", "makeTextWritingDirectionLeftToRight:", "makeTextWritingDirectionRightToLeft:", "toggleBoldface:",
    "toggleItalics:", "toggleUnderline:", "increaseSize:", "decreaseSize:", "alignLeft:", "alignCenter:",
    "alignJustified:", "alignRight:", "find:", "findNext:", "findPrevious:", "findAndReplace:", "useSelectionForFind:",
    "print:", "rename:", "duplicate:", "move:", "export:", "showWritingTools:", "undo:", "redo:",
  ]

  /// Whether a press is ⌘., which iPadOS gives as a bare Escape on the period key: with ⌘. as Esc on, it goes to the
  /// Mac as the Esc key, as iPadOS itself takes it, so a keyboard with no Esc key can still send one; off, it goes as
  /// the ⌘. the person pressed (``modifiers(usage:isEscape:flags:held:)``, ``character(_:usage:)``).
  ///
  /// - Parameters:
  ///   - usage: The press's HID usage.
  ///   - isEscape: Whether its characters, ignoring modifiers, are UIKit's Escape.
  /// - Returns: Whether it is ⌘..
  static func isCommandPeriod(usage: Int, isEscape: Bool) -> Bool {
    usage == period && isEscape
  }

  /// The modifiers a key goes to the Mac with: its own, but for ⌘., which iPadOS turns into a bare Escape on the
  /// period key. That goes with the modifier keys held, ⌘ among them, so the Mac gets the ⌘. the person pressed, which
  /// cancels a dialog or stops a command in Terminal, rather than a period. The Esc key itself is never touched.
  ///
  /// - Parameters:
  ///   - usage: The press's HID usage.
  ///   - isEscape: Whether its characters, ignoring modifiers, are UIKit's Escape, `UIKeyCommand.inputEscape`.
  ///   - flags: The modifiers UIKit gave it.
  ///   - held: The modifiers of the modifier keys held, as their own presses showed them.
  /// - Returns: The modifiers it goes with.
  static func modifiers(usage: Int, isEscape: Bool, flags: Modifiers, held: Modifiers) -> Modifiers {
    usage == period && isEscape ? flags.union(held) : flags
  }

  /// The character a key types, as the Mac has it: UIKit's names for keys that type nothing read as the Mac's
  /// characters (``MobileKeyCharacters``), and the period key that iPadOS made an Escape with ⌘ types its period.
  ///
  /// - Parameters:
  ///   - characters: The press's characters, ignoring modifiers, as UIKit gives them.
  ///   - usage: The press's HID usage.
  /// - Returns: The Mac's character for it.
  static func character(_ characters: String, usage: Int) -> String {
    usage == period && characters == MobileKeyCharacters.escape ? "." : MobileKeyCharacters.mac(characters)
  }

  /// Whether a view taking the keys refuses an action UIKit asks it about, as for a menu item or the system's own key
  /// command. While controlling it refuses all but the paste, so nothing of the system's answers a press meant for the
  /// Mac and the press reaches the view; while watching it refuses only the paste, as there is nothing here to paste
  /// into, and leaves every other action to the views behind it.
  ///
  /// - Parameters:
  ///   - isPaste: Whether the action is `paste:`.
  ///   - controlling: Whether the person is controlling the Mac.
  /// - Returns: Whether it is refused.
  static func refuses(isPaste: Bool, controlling: Bool) -> Bool {
    isPaste != controlling
  }

  /// Whether a view taking the keys stops the search for an action's target at itself, so nothing behind it, the
  /// window, the scene or the app, answers. While controlling, every one of the system's own actions but the paste
  /// stops there, so none of the system's menu items or key commands answers a press meant for the Mac, and the press
  /// reaches the view; Echo's own menu items, whose actions aren't the system's, are found as ever, so Give Back
  /// Control and the Mac's items work from the menu. While watching none stops. Quit, Hide and the app switcher are
  /// iPadOS's own and never ask.
  ///
  /// - Parameters:
  ///   - action: The action's name, as `copy:`.
  ///   - controlling: Whether the person is controlling the Mac.
  /// - Returns: Whether the search stops.
  static func stops(action: String, controlling: Bool) -> Bool {
    controlling && action != paste && systemActions.contains(action)
  }
}
