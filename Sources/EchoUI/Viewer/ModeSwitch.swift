/// How a bar over a visit shows Watch and Control, and which of the Mac's displays shows, as its width leaves room
/// (``ViewerLayout/modeSwitch(width:oneColumn:)``).
enum ModeSwitch: Equatable {
  /// The display's button and Watch · Control, two segments, before the menu the controls fold into, on a bar more than
  /// one column wide.
  case segments
  /// Beside the menu the controls fold into, a round button for the display and one that shows the mode it is in and
  /// switches at a tap.
  case button
  /// Inside the menu the controls fold into, on a bar too narrow for buttons beside it.
  case menu
}
