import EchoFront

/// What a zoom to type waits for while the room Echo's keyboard takes is still to come (``TypingZoom/roomWait``): it
/// holds where it starts until the room changes or the wait runs out, so it moves once, to where it rests in that
/// room; and past Fit it asks the Mac for where it rests only then, never for a room about to change. Any other zoom
/// waits for nothing. Times are on the refreshes' clock, in seconds. Pure.
nonisolated struct ZoomWaits: Equatable {
  /// When the Mac is asked for where the zoom rests; nil once asked, and for one that asks at once.
  private(set) var ask: Double?
  /// Until when the zoom holds where it starts; nil while it doesn't.
  private(set) var settle: Double?

  /// Waits for nothing, as with no zoom under way.
  static let none = ZoomWaits()

  /// The waits of a zoom that starts settling at `now`.
  ///
  /// - Parameters:
  ///   - now: When it starts.
  ///   - typing: Whether it is the zoom to type.
  ///   - roomComing: Whether the room Echo's keyboard takes is still to come.
  ///   - pastFit: Whether it rests past Fit.
  /// - Returns: The waits.
  static func settling(at now: Double, typing: Bool, roomComing: Bool, pastFit: Bool) -> ZoomWaits {
    let waits = typing && roomComing
    var made = ZoomWaits()
    made.settle = waits ? now + TypingZoom.roomWait : nil
    made.ask = waits && pastFit ? now + TypingZoom.roomWait : nil
    return made
  }

  /// Whether the Mac is asked as the zoom starts, rather than once the wait runs out.
  var asksAtOnce: Bool {
    ask == nil
  }

  /// A refresh at `time` steps the zoom.
  ///
  /// - Parameters:
  ///   - time: When the refresh shows.
  ///   - began: When the settle began; nil for one no refresh has stepped yet.
  ///   - roomComing: Whether the room Echo's keyboard takes is still to come.
  /// - Returns: Whether the Mac is asked now, and whether the zoom still holds where it starts.
  mutating func step(at time: Double, began: Double?, roomComing: Bool) -> (asks: Bool, holds: Bool) {
    var asks = false
    if let due = ask, time >= due {
      ask = nil
      asks = true
    }
    if began == nil, let due = settle, time < due, roomComing {
      return (asks, true)
    }
    settle = nil
    return (asks, false)
  }

  /// The zoom aims again at a new resting place: the Mac is asked for it now, unless the zoom still waits to ask while
  /// the room Echo's keyboard takes is to come.
  ///
  /// - Parameter roomComing: Whether the room Echo's keyboard takes is still to come.
  /// - Returns: Whether the Mac is asked now.
  mutating func reaimed(roomComing: Bool) -> Bool {
    guard ask == nil || !roomComing else {
      return false
    }
    ask = nil
    return true
  }
}
