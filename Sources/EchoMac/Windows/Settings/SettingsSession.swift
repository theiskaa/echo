import EchoFront
import EchoUI

/// What Settings keeps of its own: the section shown, the ones Back and Forward go to, and this Mac's name and icon
/// while they are changed here.
struct SettingsSession: Equatable {
  /// What a change to Settings' own state leaves for the window to do.
  struct Effects: Equatable {
    /// This Mac's name and icon to keep as they show, when changing them ended with them kept.
    var keep: MacEdit?
    /// Whether the control shortcut being recorded is let go.
    var stopsRecording = false
  }

  /// The section shown.
  private(set) var section = SettingsSection.thisMac
  // The sections shown before it, the last one last, and those Back left, the next one last.
  private var past: [SettingsSection] = []
  private var ahead: [SettingsSection] = []
  /// This Mac's name and icon while the person changes them here.
  var editing: MacEdit?

  /// Whether a section was shown before this one.
  var canGoBack: Bool {
    !past.isEmpty
  }

  /// Whether Back left a section to go forward to.
  var canGoForward: Bool {
    !ahead.isEmpty
  }

  /// Turns to a section, from which Back returns to the one shown. Leaving the section shown ends what was under way in
  /// it: a name being changed is kept as it shows, as a click away from the editor does, and a shortcut being recorded
  /// is let go. The section shown turned to again changes nothing.
  ///
  /// - Parameter section: The section.
  /// - Returns: What leaving the section shown leaves for the window.
  mutating func turn(to section: SettingsSection) -> Effects {
    guard section != self.section else {
      return Effects()
    }
    past.append(self.section)
    ahead = []
    return leave(for: section)
  }

  /// Goes back to the section shown before this one, if one was, leaving this one as turning does.
  ///
  /// - Returns: What leaving the section shown leaves for the window.
  mutating func goBack() -> Effects {
    guard let last = past.popLast() else {
      return Effects()
    }
    ahead.append(section)
    return leave(for: last)
  }

  /// Goes forward to the section Back left, if it left one, leaving this one as turning does.
  ///
  /// - Returns: What leaving the section shown leaves for the window.
  mutating func goForward() -> Effects {
    guard let next = ahead.popLast() else {
      return Effects()
    }
    past.append(section)
    return leave(for: next)
  }

  private mutating func leave(for section: SettingsSection) -> Effects {
    self.section = section
    return Effects(keep: keepEdit().keep, stopsRecording: true)
  }

  /// Ends changing this Mac's name and icon, if they are being changed, keeping them as they show.
  ///
  /// - Returns: What is kept.
  mutating func keepEdit() -> Effects {
    Effects(keep: MacEdit.answer(.save, to: &editing))
  }

  /// Takes in what the person did in the editor of this Mac's name and icon.
  ///
  /// - Parameter change: What they did.
  /// - Returns: What is kept, on Save.
  mutating func edit(_ change: MacEditorEvent) -> Effects {
    Effects(keep: MacEdit.answer(change, to: &editing))
  }
}
