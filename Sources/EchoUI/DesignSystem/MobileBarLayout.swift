import SwiftUI

/// The bar over a visit on iOS as its width arranges it: how Watch and Control show, and whether by their symbols
/// alone, whether the bar has the middle width, where the Mac's name stands over its state, and which one place has the
/// way out, in a glass of its own where that is the bar. Pure.
struct MobileBarLayout: Equatable {
  /// The way out's symbol, as the round button and in the menu: the system's close mark.
  static let leaveSymbol = "xmark"

  /// Where the way out of a visit stands: always in one place.
  enum Leave: CaseIterable {
    /// The round button with the close mark, while there are no controls and so no menu: Cancel, Close or Disconnect.
    case mark
    /// The word Disconnect at the bar's trailing end.
    case words
    /// The last item of the menu the controls fold into, on a bar with no room for the word.
    case menu
  }

  /// How Watch and Control show.
  let modeSwitch: ModeSwitch
  /// Whether the round button of Watch and Control stands in the bar: not while the page has Take Control, which does
  /// the same under words.
  let hasModeButton: Bool
  /// Whether the bar has the middle width: more than one column wide but narrower than ``ViewerLayout/middleBar``, as
  /// an upright iPad, or a window beside another app.
  let middle: Bool
  /// Whether Watch · Control show their symbols alone, on a bar narrower than ``ViewerLayout/wordsBar``.
  let iconsOnly: Bool
  /// Whether the display's button says its name, where the bar is wider than the middle, or is its symbol alone.
  let namesDisplay: Bool
  /// Where the way out stands.
  let leave: Leave
  /// Whether the way out stands in a glass of its own: wherever the Mac's controls or Actions stand beside it, so a
  /// thumb going for them never lands on it.
  let leaveApart: Bool

  /// Lays the bar out.
  ///
  /// - Parameters:
  ///   - width: The bar's width.
  ///   - end: Where what the display reserves at the bar's end starts, as a Duo's clock; nil with none.
  ///   - oneColumn: Whether the window is one column wide.
  ///   - controls: Whether the Mac's controls stand in the bar.
  ///   - actions: Whether Actions alone stands in it, with no controls.
  ///   - takeControl: Whether Take Control stands on the page.
  ///   - size: The text's size.
  init(
    width: CGFloat,
    end: CGFloat? = nil,
    oneColumn: Bool,
    controls: Bool,
    actions: Bool = false,
    takeControl: Bool = false,
    at size: DynamicTypeSize = .large
  ) {
    modeSwitch = ViewerLayout.modeSwitch(width: end ?? width, oneColumn: oneColumn, at: size)
    hasModeButton = modeSwitch == .button && !takeControl
    middle = !oneColumn && width < ViewerLayout.middleBar
    namesDisplay = !oneColumn && !middle
    iconsOnly = width < ViewerLayout.wordsBar
    leave = Self.leave(controls: controls, words: !iconsOnly)
    leaveApart = controls || actions
  }

  /// Where the way out stands: in the menu or by its word beside it once the Mac's controls show.
  ///
  /// - Parameters:
  ///   - controls: Whether the Mac's controls, and so their menu, show.
  ///   - words: Whether the bar has room for words; false beside a sideways picture, whose rails have none.
  /// - Returns: Where.
  static func leave(controls: Bool, words: Bool = false) -> Leave {
    guard controls else {
      return .mark
    }
    return words ? .words : .menu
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
