extension InputMessage {
  /// When the viewer sent a key, pointer move, click, scroll, paste, typed text, system action, password or thing to
  /// open; nil for the messages that carry no such time.
  public var sent: UInt64? {
    switch self {
    case .key(let key): key.sent
    case .paste(let paste): paste.key.sent
    case .pointer(let pointer): pointer.sent
    case .click(let click): click.sent
    case .scroll(let scroll): scroll.sent
    case .text(let text): text.sent
    case .systemAction(let request): request.sent
    case .unlock(let password): password.typed.sent
    case .open(let thing): thing.sent
    case .frameAck, .letGo, .draggedOut, .clipboard: nil
    }
  }

  /// The message with its send time set, for the kinds that carry one; the others come back unchanged.
  ///
  /// - Parameter now: Nanoseconds of the viewer's host time.
  /// - Returns: The stamped message.
  public func stamped(_ now: UInt64) -> InputMessage {
    switch self {
    case .key(var key):
      key.sent = now
      return .key(key)
    case .pointer(var pointer):
      pointer.sent = now
      return .pointer(pointer)
    case .click(var click):
      click.sent = now
      return .click(click)
    case .scroll(var scroll):
      scroll.sent = now
      return .scroll(scroll)
    case .paste(var paste):
      paste.key.sent = now
      return .paste(paste)
    case .text(var text):
      text.sent = now
      return .text(text)
    case .systemAction(var request):
      request.sent = now
      return .systemAction(request)
    case .unlock(var password):
      password.typed.sent = now
      return .unlock(password)
    case .open(var thing):
      thing.sent = now
      return .open(thing)
    case .frameAck, .letGo, .draggedOut, .clipboard:
      return self
    }
  }

  /// Whether it lets go of a key or a button, or ends a scroll gesture or its coasting: what a shared Mac posts even
  /// when it comes late, so nothing stays down or mid-gesture.
  public var releases: Bool {
    switch self {
    case .key(let key): !key.down
    case .click(let click): !click.down
    case .scroll(let scroll):
      scroll.phase == .ended || scroll.phase == .cancelled || scroll.momentum == .ended
    case .frameAck, .pointer, .letGo, .draggedOut, .clipboard, .paste, .text, .systemAction, .unlock, .open: false
    }
  }
}
