import EchoUI

/// Whether the keys row shows, and whether its keys send. It shows only while the person controls the Mac, or will once
/// a paused picture comes back, with the picture there and nothing over it; and then only while it helps: no hardware
/// keyboard is attached, the last input on the picture was a finger or the Pencil, the soft keyboard is up, or the
/// person asked for it with Show Keys. With a hardware keyboard attached, a key from it or a click from a trackpad or
/// mouse hides it, unless it was asked for or the soft keyboard is up: a Magic Keyboard has no Esc, so its owner asks
/// once, and it stays until Hide Keys. While input doesn't go to the Mac, as the picture is paused, the window isn't
/// key, the scene isn't active or the saving mark's card is open, it stays, dimmed, and its keys take no touch, so a
/// tap is never lost without a sign. Pure.
nonisolated enum KeyRowShown: Equatable {
  /// It doesn't show.
  case hidden
  /// It shows, and its keys send.
  case live
  /// It shows dimmed, and its keys take no touch.
  case dimmed

  /// Whether the row shows now.
  ///
  /// - Parameters:
  ///   - chrome: What the visit shows round its picture; nil with no visit.
  ///   - covered: Whether the list of Macs, Settings or Help › Gestures is over the picture.
  ///   - asked: Whether the person asked for the row with Show Keys.
  ///   - keyboardUp: Whether the on-screen keyboard is up; never until typing with it is built, which comes next.
  ///   - last: What the person last used on the picture, if anything yet.
  ///   - hardwareKeyboard: Whether a hardware keyboard is attached.
  ///   - sending: Whether input goes to the Mac now.
  /// - Returns: Whether it shows.
  static func of(
    _ chrome: ViewerChromeState?,
    covered: Bool,
    asked: Bool,
    keyboardUp: Bool,
    last: LastInput?,
    hardwareKeyboard: Bool,
    sending: Bool
  ) -> KeyRowShown {
    guard let chrome, chrome.hasPicture, chrome.message == nil, chrome.chosen == .controlling, !covered else {
      return .hidden
    }
    guard asked || keyboardUp || last == .touch || !hardwareKeyboard else {
      return .hidden
    }
    return sending ? .live : .dimmed
  }
}
