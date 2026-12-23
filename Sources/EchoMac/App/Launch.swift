/// What opens as Echo starts.
enum Launch: Equatable {
  /// Nothing but the menu bar item.
  case menuBarOnly
  /// The window a guide cut short by Quit & Reopen came from.
  case guide
  /// The main window, with the splash over it or without.
  case window(splash: Bool)

  /// What opens: the guide's window when a reopened copy picks a guide up; nothing at login; else the main window,
  /// with the splash unless Echo opened itself again. The introduction is in the main window, so it changes nothing.
  ///
  /// - Parameters:
  ///   - atLogin: Whether macOS opened Echo as the person logged in.
  ///   - resumesGuide: Whether a guide cut short by Quit & Reopen picks up now.
  ///   - reopened: Whether Echo opened this copy in its own place.
  /// - Returns: What opens.
  static func opening(atLogin: Bool, resumesGuide: Bool, reopened: Bool) -> Launch {
    if resumesGuide {
      return .guide
    }
    return atLogin ? .menuBarOnly : .window(splash: !reopened)
  }
}
