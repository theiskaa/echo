import CoreGraphics
import EchoFront
import EchoUI

/// What Settings keeps of its own: the sections visited and the one shown, what is searched, the sidebar, where the
/// window buttons end, and this Mac's name and icon while they are changed here.
struct SettingsSession: Equatable {
  /// What a change to Settings' own state leaves for the window to do.
  struct Effects: Equatable {
    /// This Mac's name and icon to keep as they show, when changing them ended with them kept.
    var keep: MacEdit?
    /// Whether the control shortcut being recorded is let go.
    var stopsRecording = false
  }

  /// The sections visited, with the one shown.
  var history = SettingsHistory(.sharing)
  /// What is typed in the sidebar's search; empty while nothing is searched.
  var query = ""
  /// Beside the page or hidden.
  var sidebar = SidebarMode.shown
  /// Where the window buttons end, measured by the window.
  var windowButtons = MainLayout.windowButtons
  /// This Mac's name and icon while the person changes them here.
  var editing: MacEdit?

  /// The section shown.
  var section: SettingsSection {
    history.shown
  }

  /// Turns to a section, as a visit back and forward pass through. Leaving the section shown ends what was under way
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
    history.visit(section)
    return effects
  }

  /// Goes back or forward a section, where there is one, leaving the one shown as turning does.
  ///
  /// - Parameter back: Whether it goes back.
  /// - Returns: What leaving the section shown leaves for the window.
  mutating func step(back: Bool) -> Effects {
    guard (back ? history.back : history.forward) != nil else {
      return Effects()
    }
    let effects = leave()
    if back {
      history.goBack()
    } else {
      history.goForward()
    }
    return effects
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
}
