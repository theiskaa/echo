/// How a bar over a visit shows Watch and Control, and which of the Mac's displays shows, as its width leaves room
/// (``ViewerLayout/modeSwitch(width:oneColumn:at:)``).
enum ModeSwitch: Equatable {
  /// The display's button and Watch · Control, two segments, before the menu the controls fold into, on a bar more than
  /// one column wide.
  case segments
  /// Beside the menu the controls fold into, with the displays in it, a round button that shows the mode it is in and
  /// switches at a tap.
  case button
  /// Inside the menu the controls fold into, on a bar too narrow for buttons beside it.
  case menu

  /// Whether the menu has the displays, as the bar has no room for their button beside the Mac's name.
  var displaysInMenu: Bool {
    self != .segments
  }
}
