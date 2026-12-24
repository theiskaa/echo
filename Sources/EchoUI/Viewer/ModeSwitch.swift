/// How a bar over a visit shows Watch and Control, as its width leaves room
/// (``ViewerLayout/modeSwitch(width:oneColumn:)``).
enum ModeSwitch: Equatable {
  /// Watch · Control, two segments before the menu the controls fold into, on a bar more than one column wide.
  case segments
  /// One round button beside the menu the controls fold into, showing the mode it is in and switching at a tap.
  case button
  /// Inside the menu the controls fold into, on a bar too narrow for the button beside it.
  case menu
}
