import EchoWire

extension InputMessage {
  /// The message as what follows keys here sees it: a paste as its ⌘V, which is posted once its text is on the
  /// clipboard; any other as it is.
  var postedAs: InputMessage {
    guard case .paste(let paste) = self else {
      return self
    }
    return .key(paste.key)
  }
}
