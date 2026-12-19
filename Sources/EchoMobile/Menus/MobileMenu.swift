import EchoUI

/// The window's menu bar as the window in front gives it: what it shows, and where what the person chooses goes. Two
/// are the same when they show the same, so the menu bar is built again only as what it shows changes, not each time
/// the window draws.
struct MobileMenu: Equatable {
  /// What the menu bar shows.
  let state: MobileMenuState
  /// Receives what the person chooses.
  let send: (MobileEvent) -> Void

  static func == (lhs: MobileMenu, rhs: MobileMenu) -> Bool {
    lhs.state == rhs.state
  }
}
