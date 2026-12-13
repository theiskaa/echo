import SwiftUI

/// The bar over a visit on iOS as its width arranges it: how Watch and Control show, which says how the Mac's controls
/// stand, whether the bar has the middle width, where the Mac's name stands over its state and the controls show
/// their symbols, and whether Disconnect, the system's close symbol in its own round button at the bar's trailing end
/// on every width, stands in a glass of its own, apart from them. Pure.
struct MobileBarLayout: Equatable {
  /// Disconnect's symbol, on every width: the system's close mark, never its word.
  static let leaveSymbol = "xmark"

  /// How Watch and Control show.
  let modeSwitch: ModeSwitch
  /// Whether the bar has the middle width: more than one column wide but narrower than ``ViewerLayout/middleBar``, as
  /// an upright iPad, or a window beside another app. The controls stand as segments there, with the display and
  /// Watch · Control as their symbols.
  let middle: Bool
  /// Whether Disconnect stands in a glass of its own: wherever the Mac's controls stand beside it, so a thumb going
  /// for them never lands on it.
  let leaveApart: Bool

  /// Lays the bar out.
  ///
  /// - Parameters:
  ///   - width: The bar's width.
  ///   - oneColumn: Whether the window is one column wide.
  ///   - controls: Whether the Mac's controls stand in the bar.
  init(width: CGFloat, oneColumn: Bool, controls: Bool) {
    modeSwitch = ViewerLayout.modeSwitch(width: width, oneColumn: oneColumn)
    middle = !oneColumn && width < ViewerLayout.middleBar
    leaveApart = controls
  }

  /// Whether the Mac's name stands over its state rather than beside it: beside Watch and Control as one button, and
  /// on a bar of the middle width, so the state is never cut.
  var stacked: Bool {
    modeSwitch == .button || middle
  }
}
