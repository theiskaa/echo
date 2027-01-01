import SwiftUI

/// The bar over a visit on iOS as its width arranges it: how Watch and Control show, and whether by their symbols
/// alone, whether the bar has the middle width, where the Mac's name stands over its state, and which one place has the
/// way out, in a glass of its own where that is the bar. Pure.
struct MobileBarLayout: Equatable {
  /// The mark of Close, and of the way out in the menu beside its word: the system's.
  static let leaveSymbol = "xmark"

  /// Where the way out of a visit stands: always in one place, and always said, as a round close mark only closes.
  enum Leave {
    /// Its word at the bar's trailing end: Disconnect, or Cancel before the Mac let this device in.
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
    leave = controls && iconsOnly ? .menu : .words
    leaveApart = controls || actions
  }

  /// Whether the Mac's name stands over its state rather than beside it: on every bar one column wide, and on one of
  /// the middle width, so neither takes the other's room.
  var stacked: Bool {
    isNarrow || middle
  }

  /// Whether the group of a narrow bar keeps the room of its button for Watch and Control while Take Control stands on
  /// the page, so the Mac's name stays as the button comes and goes.
  var keepsModeRoom: Bool {
    modeSwitch == .button && !hasModeButton
  }

  /// Whether the bar is one column wide, where the name's line is the name's alone (``HeaderTitle/keepsNameLine``).
  var isNarrow: Bool {
    modeSwitch.displaysInMenu
  }
}
