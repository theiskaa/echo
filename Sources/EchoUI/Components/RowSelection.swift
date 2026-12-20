/// How a sidebar's chosen row is drawn.
enum RowSelection {
  /// On a raised pill, as the main window's sidebar.
  case raised
  /// Filled with the accent, its words in white, as System Settings' sidebar: grey while the window isn't in front.
  case accent
}
