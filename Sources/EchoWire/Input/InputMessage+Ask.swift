extension InputMessage {
  /// Which start of the shared Mac's picture a move, a click or a scroll was aimed at, by the viewport number that
  /// start answers; nil for the messages that land at no place.
  public var ask: UInt32? {
    switch self {
    case .pointer(let pointer): pointer.ask
    case .click(let click): click.ask
    case .scroll(let scroll): scroll.ask
    case .frameAck, .key, .letGo, .draggedOut, .clipboard, .text, .systemAction: nil
    }
  }

  /// The message aimed at the start that answers the viewport numbered `ask`, for the kinds that land at a place; the
  /// others come back unchanged.
  ///
  /// - Parameter ask: The viewport number the start answers.
  /// - Returns: The message.
  public func asked(_ ask: UInt32) -> InputMessage {
    switch self {
    case .pointer(var pointer):
      pointer.ask = ask
      return .pointer(pointer)
    case .click(var click):
      click.ask = ask
      return .click(click)
    case .scroll(var scroll):
      scroll.ask = ask
      return .scroll(scroll)
    case .frameAck, .key, .letGo, .draggedOut, .clipboard, .text, .systemAction:
      return self
    }
  }
}
