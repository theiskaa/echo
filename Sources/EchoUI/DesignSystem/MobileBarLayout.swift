import SwiftUI

/// The bar over a visit on iOS as its width arranges it: how Watch and Control show, which says how the Mac's controls
/// stand, and where Disconnect stands beside them. Pure.
struct MobileBarLayout: Equatable {
  /// Where Disconnect, or Cancel before the Mac let this device in, stands.
  enum Leave: Equatable {
    /// On its own in words, where the bar has room for them.
    case words
    /// On its own as the system's close symbol.
    case symbol
    /// As the close symbol that ends the group Watch or Control's button and the menu beside it make.
    case grouped
  }

  /// How Watch and Control show.
  let modeSwitch: ModeSwitch
  /// Where Disconnect stands.
  let leave: Leave

  /// Lays the bar out.
  ///
  /// - Parameters:
  ///   - width: The bar's width.
  ///   - oneColumn: Whether the window is one column wide.
  ///   - hasControls: Whether the bar shows the Mac's controls, as while a picture shows.
  init(width: CGFloat, oneColumn: Bool, hasControls: Bool) {
    let modeSwitch = ViewerLayout.modeSwitch(width: width, oneColumn: oneColumn)
    self.modeSwitch = modeSwitch
    if width >= ViewerLayout.leaveInWords {
      leave = .words
    } else if hasControls, modeSwitch == .button {
      leave = .grouped
    } else {
      leave = .symbol
    }
  }
}
