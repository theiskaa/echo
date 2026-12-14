import CoreGraphics
import EchoFront
import EchoUI

/// What Settings keeps of its own: the sections visited and the one shown, what is searched, the sidebar, where the
/// window buttons end, and this Mac's name and icon while they are changed here.
struct SettingsSession: Equatable {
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
}
