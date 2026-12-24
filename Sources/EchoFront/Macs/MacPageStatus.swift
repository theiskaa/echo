/// How a Mac's page says where the Mac stands, under its name.
package enum MacPageStatus: Equatable {
  /// A badge on the icon's corner, but for an offline Mac, and a line: how the Mac is reached while it can be opened,
  /// what helps while it is offline or not shared, else its row's state.
  case badged
  /// The row's dot before the line given, and no badge.
  case line(String)
}
