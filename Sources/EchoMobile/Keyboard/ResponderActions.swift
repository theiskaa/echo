/// Which of the system's actions a view taking the keys answers, and which it leaves to the views behind it.
nonisolated enum ResponderActions {
  // The paste's action, the one of the system's that a view taking the keys answers while controlling.
  private static let paste = "paste:"
  // The system's own actions that its menu items and key commands send along the responder chain: editing, the
  // selection, text styles and alignment, finding, undoing, and the file items, as `UIResponderStandardEditActions`
  // and the system's menus have them, and the window's Close, so ⌘W closes the Mac's tab or window, not Echo's.
  // Echo's own menu items send actions of their own, which aren't among them.
  private static let systemActions: Set<String> = [
    "performClose:", "cut:", "copy:", "paste:", "pasteAndMatchStyle:", "pasteAndGo:", "pasteAndSearch:", "select:",
    "selectAll:", "delete:", "makeTextWritingDirectionLeftToRight:", "makeTextWritingDirectionRightToLeft:",
    "toggleBoldface:", "toggleItalics:", "toggleUnderline:", "increaseSize:", "decreaseSize:", "alignLeft:",
    "alignCenter:", "alignJustified:", "alignRight:", "find:", "findNext:", "findPrevious:", "findAndReplace:",
    "useSelectionForFind:", "print:", "rename:", "duplicate:", "move:", "export:", "showWritingTools:", "undo:",
    "redo:",
  ]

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
