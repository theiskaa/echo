/// A card's way on and off the screen (``CardFade``), and whether it is there and has the keyboard, as the prompt and
/// the banner act on it. The tests hand in their own, so no card of theirs ever shows.
struct CardOnScreen {
  /// Whether the card is on the screen.
  var isUp: () -> Bool
  /// Whether the card has the keyboard.
  var isKey: () -> Bool
  /// Brings the card in front without taking the keyboard.
  var show: () -> Void
  /// Fades the card out, then takes it off the screen.
  var hide: () -> Void
  /// Takes the card off the screen at once, with the keyboard if it had it.
  var drop: () -> Void
  /// Changes what the card shows, out of sight.
  var swap: (_ change: @escaping @MainActor () -> Void) -> Void

  /// The window's own.
  ///
  /// - Parameter window: The card's window.
  /// - Returns: Its way on and off the screen.
  static func live(_ window: CardWindow) -> CardOnScreen {
    let fade = CardFade(window)
    return CardOnScreen(
      isUp: { window.isVisible },
      isKey: { window.isKeyWindow },
      show: fade.show,
      hide: fade.hide,
      drop: fade.drop,
      swap: fade.swap
    )
  }
}
