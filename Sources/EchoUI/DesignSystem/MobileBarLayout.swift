import SwiftUI

/// The bar over a visit on iOS as its width arranges it: how Watch and Control show, which says how the Mac's controls
/// stand, and how Disconnect, which always stands apart from them at the bar's trailing end, shows. Pure.
struct MobileBarLayout: Equatable {
  /// How Disconnect, or Cancel before the Mac let this device in, shows.
  enum Leave: Equatable {
    /// In words, where the bar has room for them.
    case words
    /// As the system's close symbol in its own round button.
    case symbol
  }

  /// How Watch and Control show.
  let modeSwitch: ModeSwitch
  /// How Disconnect shows.
  let leave: Leave

  /// Lays the bar out.
  ///
  /// - Parameters:
  ///   - width: The bar's width.
  ///   - oneColumn: Whether the window is one column wide.
  init(width: CGFloat, oneColumn: Bool) {
    modeSwitch = ViewerLayout.modeSwitch(width: width, oneColumn: oneColumn)
    leave = width >= ViewerLayout.leaveInWords ? .words : .symbol
  }
}
