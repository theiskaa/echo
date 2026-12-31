import SwiftUI

/// The bar over a visit on iOS as its width arranges it: how Watch and Control show, and whether by their symbols
/// alone, whether the bar has the middle width, where the Mac's name stands over its state, and whether Disconnect, the
/// system's close symbol in its own round button at the bar's trailing end on every width, stands in a glass of its
/// own, apart from them. Pure.
struct MobileBarLayout: Equatable {
  /// Disconnect's symbol, on every width: the system's close mark, never its word.
  static let leaveSymbol = "xmark"

  /// How Watch and Control show.
  let modeSwitch: ModeSwitch
  /// Whether the bar has the middle width: more than one column wide but narrower than ``ViewerLayout/middleBar``, as
  /// an upright iPad, or a window beside another app.
  let middle: Bool
  /// Whether Watch · Control show their symbols alone, on a bar narrower than ``ViewerLayout/wordsBar``.
  let iconsOnly: Bool
  /// Whether the display's button says its name, where the bar is wider than the middle, or is its symbol alone.
  let namesDisplay: Bool
  /// Whether Disconnect stands in a glass of its own: wherever the Mac's controls or Actions stand beside it, so a
  /// thumb going for them never lands on it.
  let leaveApart: Bool

  /// Lays the bar out.
  ///
  /// - Parameters:
  ///   - width: The bar's width.
  ///   - end: Where what the display reserves at the bar's end starts, as a Duo's clock; nil with none.
  ///   - oneColumn: Whether the window is one column wide.
  ///   - controls: Whether the Mac's controls, or Actions alone, stand in the bar.
  ///   - size: The text's size.
  init(
    width: CGFloat,
    end: CGFloat? = nil,
    oneColumn: Bool,
    controls: Bool,
    at size: DynamicTypeSize = .large
  ) {
    modeSwitch = ViewerLayout.modeSwitch(width: end ?? width, oneColumn: oneColumn, at: size)
    middle = !oneColumn && width < ViewerLayout.middleBar
    namesDisplay = !oneColumn && !middle
    iconsOnly = width < ViewerLayout.wordsBar
    leaveApart = controls
  }

  /// Whether the Mac's name stands over its state rather than beside it: on every bar one column wide, and on one of
  /// the middle width, so neither takes the other's room.
  var stacked: Bool {
    isNarrow || middle
  }

  /// Whether the bar is one column wide, where the name's line is the name's alone (``HeaderTitle/keepsNameLine``).
  var isNarrow: Bool {
    modeSwitch.displaysInMenu
  }
}
