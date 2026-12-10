import EchoUI

/// When the keys row shows. Only while the person controls the Mac, or will once a paused picture comes back, with the
/// picture there and nothing over it; and then only while it helps: the last input on the picture was a finger or the
/// Pencil, the soft keyboard is up, or the person asked for it with Show Keys. A key from a hardware keyboard or a
/// click from a trackpad or mouse hides it, unless it was asked for or the soft keyboard is up: a Magic Keyboard has no
/// Esc, so its owner asks once, and it stays until Hide Keys. While the picture is paused it stays, dimmed, and its
/// keys send nothing. Pure.
nonisolated enum KeyRowShows {
  /// What the person last used on the picture.
  enum Input: Equatable {
    /// A finger or the Pencil.
    case touch
    /// A key from a hardware keyboard, or a click from a trackpad or mouse.
    case keyOrClick
  }

  /// Whether the row shows, and whether its keys send.
  enum Shown: Equatable {
    /// It doesn't show.
    case hidden
    /// It shows, and its keys send.
    case live
    /// It shows dimmed, as the picture is paused, and its keys send nothing.
    case dimmed
  }

  /// Whether the row shows now.
  ///
  /// - Parameters:
  ///   - chrome: What the visit shows round its picture; nil with no visit.
  ///   - covered: Whether a sheet or the list of Macs is over the picture.
  ///   - asked: Whether the person asked for the row with Show Keys.
  ///   - keyboardUp: Whether the soft keyboard is up.
  ///   - last: What the person last used on the picture, if anything yet.
  /// - Returns: Whether it shows.
  static func shown(
    _ chrome: ViewerChromeState?,
    covered: Bool,
    asked: Bool,
    keyboardUp: Bool,
    last: Input?
  ) -> Shown {
    guard let chrome, chrome.hasPicture, chrome.message == nil, chrome.chosen == .controlling, !covered else {
      return .hidden
    }
    guard asked || keyboardUp || last == .touch else {
      return .hidden
    }
    return chrome.dimmed ? .dimmed : .live
  }
}
