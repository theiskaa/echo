import EchoUI

/// The window's menu bar as the window in front gives it: what it shows, and where what the person chooses goes.
struct MobileMenu {
  /// What the menu bar shows.
  let state: MobileMenuState
  /// Receives what the person chooses.
  let send: (MobileEvent) -> Void
}
