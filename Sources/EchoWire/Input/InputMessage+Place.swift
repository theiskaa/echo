extension InputMessage {
  /// The place of the picture a move, a click or a scroll was aimed at (``StreamStarted/place``); nil for the messages
  /// that land at no place.
  public var place: UInt32? {
    switch self {
    case .pointer(let pointer): pointer.place
    case .click(let click): click.place
    case .scroll(let scroll): scroll.place
    case .frameAck, .key, .letGo, .draggedOut, .clipboard, .paste, .text, .systemAction, .unlock, .open: nil
    }
  }

  /// The message aimed at the picture of `place`, for the kinds that land at a place; the others come back unchanged.
  ///
  /// - Parameter place: The place, as the picture's start says.
  /// - Returns: The message.
  public func placed(_ place: UInt32) -> InputMessage {
    switch self {
    case .pointer(var pointer):
      pointer.place = place
      return .pointer(pointer)
    case .click(var click):
      click.place = place
      return .click(click)
    case .scroll(var scroll):
      scroll.place = place
      return .scroll(scroll)
    case .frameAck, .key, .letGo, .draggedOut, .clipboard, .paste, .text, .systemAction, .unlock, .open:
      return self
    }
  }
}
