import CoreGraphics
import EchoFront
import EchoUI

/// What Settings keeps of its own: the section shown, what is searched, the sidebar, where the
/// window buttons end, and this Mac's name and icon while they are changed here.
struct SettingsSession: Equatable {
  /// What a change to Settings' own state leaves for the window to do.
  struct Effects: Equatable {
    /// This Mac's name and icon to keep as they show, when changing them ended with them kept.
    var keep: MacEdit?
    /// Whether the control shortcut being recorded is let go.
    var stopsRecording = false
  }

  /// The section shown.
  var section = SettingsSection.sharing
  /// What is typed in the sidebar's search; empty while nothing is searched.
  var query = ""
  /// Beside the page or hidden.
  var sidebar = SidebarMode.shown
  /// Where the window buttons end, measured by the window.
  var windowButtons = MainLayout.windowButtons
  /// This Mac's name and icon while the person changes them here.
  var editing: MacEdit?

  /// The section above the one shown in the sidebar; nil at the first.
  var previous: SettingsSection? {
    neighbour(-1)
  }

  /// The section below the one shown in the sidebar; nil at the last.
  var next: SettingsSection? {
    neighbour(1)
  }

  /// Turns to a section, as the previous and next section do. Leaving the section shown ends what was under way
  /// in it: a name being changed is kept as it shows, as a click away from the editor does, and a shortcut being
  /// recorded is let go. The section shown turned to again changes nothing.
  ///
  /// - Parameter section: The section.
  /// - Returns: What leaving the section shown leaves for the window.
  mutating func turn(to section: SettingsSection) -> Effects {
    guard section != self.section else {
      return Effects()
    }
    let effects = leave()
    self.section = section
    return effects
  }

  /// Turns to the section above or below the one shown in the sidebar, where there is one, leaving the one shown as
  /// turning does. At the first or last section it changes nothing: it never wraps.
  ///
  /// - Parameter next: Whether it goes to the section below.
  /// - Returns: What leaving the section shown leaves for the window.
  mutating func step(next: Bool) -> Effects {
    guard let section = next ? self.next : previous else {
      return Effects()
    }
    return turn(to: section)
  }

  /// Hides the sidebar, or shows it.
  mutating func toggleSidebar() {
    sidebar = sidebar == .hidden ? .shown : .hidden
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

  private mutating func leave() -> Effects {
    Effects(keep: keepEdit().keep, stopsRecording: true)
  }

  private func neighbour(_ offset: Int) -> SettingsSection? {
    let sections = SettingsPresenter.sections
    guard let index = sections.firstIndex(of: section), sections.indices.contains(index + offset) else {
      return nil
    }
    return sections[index + offset]
  }
}
