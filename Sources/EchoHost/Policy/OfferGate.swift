import EchoWire

/// Whether what is copied on this Mac goes to the viewer, text as it is and files offered and fetched by it: only while
/// it may control this Mac, not while the screen is locked, and a fetch only of the offer standing now.
enum OfferGate {
  /// Whether a copy is offered now.
  ///
  /// - Parameters:
  ///   - mayControl: Whether the viewer may control this Mac now: never after the session was ended from here.
  ///   - locked: Whether the screen is locked.
  /// - Returns: Whether it is offered.
  static func offers(mayControl: Bool, locked: Bool) -> Bool {
    mayControl && !locked
  }

  /// Whether what was offered, or is being sent, since input had stopped `since` times still goes: only while it never
  /// stopped since, and a copy is offered now.
  ///
  /// - Parameters:
  ///   - since: How many times input had stopped as it was offered.
  ///   - stops: How many times input has stopped now.
  ///   - mayControl: Whether the viewer may control this Mac now: never after the session was ended from here.
  ///   - locked: Whether the screen is locked.
  /// - Returns: Whether it goes.
  static func goes(since: Int, stops: Int, mayControl: Bool, locked: Bool) -> Bool {
    stops == since && offers(mayControl: mayControl, locked: locked)
  }

  /// Why a fetch is refused, or nil to send what it names.
  ///
  /// - Parameters:
  ///   - fetch: The fetch.
  ///   - standing: The number of the offer standing now, if one is: none once it was fetched.
  ///   - mayControl: Whether the viewer may control this Mac now: never after the session was ended from here.
  ///   - locked: Whether the screen is locked.
  /// - Returns: The refusal, or nil.
  static func refusal(for fetch: FileFetch, standing: UInt32?, mayControl: Bool, locked: Bool) -> FileRefusal? {
    refusal(mayControl: mayControl, locked: locked) ?? (fetch.id == standing ? nil : .gone)
  }

  /// Why what was offered isn't sent now, as to a fetch the link cut and the viewer takes up, or nil to send it.
  ///
  /// - Parameters:
  ///   - mayControl: Whether the viewer may control this Mac now: never after the session was ended from here.
  ///   - locked: Whether the screen is locked.
  /// - Returns: The refusal, or nil.
  static func refusal(mayControl: Bool, locked: Bool) -> FileRefusal? {
    if locked {
      return .locked
    }
    return mayControl ? nil : .notAllowed
  }
}
