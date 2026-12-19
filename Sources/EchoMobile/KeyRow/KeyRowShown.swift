import EchoUI

/// Whether the keys row shows, and whether its keys send. It shows only while the person controls the Mac, or will once
/// a paused picture comes back, or while a trackpad stands under the picture, quiet as they watch so taking control
/// moves nothing, with the picture there and nothing over it, and not at all once the person chose Never with Show
/// Keys; and then only while it helps: no hardware keyboard is attached, the last input on the picture was a finger or
/// the Pencil, the soft keyboard is up, or the person asked for it with Show Keys. With a hardware keyboard attached, a
/// key from it or a click from a trackpad or mouse hides it, unless it was asked for or the soft keyboard is up: a
/// Magic Keyboard has no Esc, so its owner asks once, and it stays until Hide Keys. While input doesn't go to the Mac,
/// as the picture is paused, the window isn't key, the scene isn't active or the saving mark's card is open, it stays,
/// dimmed, and its keys take no touch, so a tap is never lost without a sign. Under the trackpad while the person
/// watches its keys are quiet but Actions (``KeyRowWatching``): Actions stays live, and a tap on another key says how
/// its keys go. Pure.
nonisolated enum KeyRowShown: Equatable {
  /// It doesn't show.
  case hidden
  /// It shows, and its keys send.
  case live
  /// It shows dimmed, and its keys take no touch.
  case dimmed
  /// It shows quiet as the person watches, under the trackpad: Actions stays live, and a tap on another key sends
  /// nothing but says how its keys go.
  case watching

  /// Whether the row shows now.
  ///
  /// - Parameters:
  ///   - chrome: What the visit shows round its picture; nil with no visit.
  ///   - covered: Whether the list of Macs, Settings or Help › Gestures is over the picture.
  ///   - keys: When the person chose with Show Keys that the row shows.
  ///   - helps: Whether the row helps now (``helps(keyboardUp:last:hardwareKeyboard:)``).
  ///   - sending: Whether input goes to the Mac now.
  ///   - deck: Whether the room is laid out as a trackpad under the picture, where the row shows dimmed while the
  ///     person watches, so taking control moves nothing.
  /// - Returns: Whether it shows.
  static func of(
    _ chrome: ViewerChromeState?,
    covered: Bool,
    keys: ShowKeys,
    helps: Bool,
    sending: Bool,
    deck: Bool = false
  ) -> KeyRowShown {
    guard let chrome, chrome.hasPicture, chrome.message == nil, chrome.chosen == .controlling || deck, !covered else {
      return .hidden
    }
    guard keys.shows(helping: helps) else {
      return .hidden
    }
    guard chrome.chosen == .controlling else {
      return .watching
    }
    return sending ? .live : .dimmed
  }

  /// Whether the row helps now, so Automatically shows it.
  ///
  /// - Parameters:
  ///   - keyboardUp: Whether the on-screen keyboard is up.
  ///   - last: What the person last used on the picture, if anything yet.
  ///   - hardwareKeyboard: Whether a hardware keyboard is attached.
  /// - Returns: Whether it helps.
  static func helps(keyboardUp: Bool, last: LastInput?, hardwareKeyboard: Bool) -> Bool {
    keyboardUp || last == .touch || !hardwareKeyboard
  }
}
