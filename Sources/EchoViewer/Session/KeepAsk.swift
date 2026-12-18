import EchoWire

/// One session's finding out whether the shared Mac keeps files sent to be kept: an iPad or iPhone asks once, after
/// the second welcome. The answer says it does. The reply to a clock probe sent after the ask, with no answer before
/// it, says it doesn't, as the shared Mac answers the ask before any probe sent after it and one from before drops the
/// ask. A session that never asked by the Mac's first word, a Mac viewer's or one whose Mac never welcomed again,
/// knows then that it doesn't. Each is known once; nothing after changes it.
struct KeepAsk {
  // When the ask went, in this device's host time; nil until it did.
  private var asked: UInt64?
  // Whether it is known.
  private var known = false

  /// Whether a viewer of this kind asks at all: an iPad or iPhone, which sends files to be kept; never a Mac.
  ///
  /// - Parameter device: What kind of device the viewer is.
  /// - Returns: Whether it asks.
  static func isAsked(by device: ViewerKind) -> Bool {
    switch device {
    case .mac: false
    case .iPhone, .iPad: true
    }
  }

  /// Whether to ask now: only the first time.
  ///
  /// - Parameter asks: Whether this device asks at all.
  /// - Returns: True the first time it asks.
  func asks(_ asks: Bool) -> Bool {
    asks && asked == nil && !known
  }

  /// The ask went.
  ///
  /// - Parameter at: When its send returned, in host time: a probe stamped from then on went after it.
  mutating func sent(at: UInt64) {
    asked = at
  }

  /// The shared Mac said its first word.
  ///
  /// - Returns: False when it is known now that it doesn't keep them, as nothing was asked; nil otherwise.
  mutating func spoke() -> Bool? {
    settle(asked == nil ? false : nil)
  }

  /// The shared Mac answered that it keeps them.
  ///
  /// - Returns: True when it is known now; nil for an answer to no ask, or once known.
  mutating func answered() -> Bool? {
    settle(asked == nil ? nil : true)
  }

  /// A clock reply came.
  ///
  /// - Parameter reply: The reply.
  /// - Returns: False when it is known now that the shared Mac doesn't keep them; nil otherwise.
  mutating func replied(_ reply: ClockReply) -> Bool? {
    guard let asked, reply.sent >= asked else {
      return nil
    }
    return settle(false)
  }

  private mutating func settle(_ keeps: Bool?) -> Bool? {
    guard !known, let keeps else {
      return nil
    }
    known = true
    return keeps
  }
}
