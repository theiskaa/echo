import EchoFront

/// What a zoom to type waits for while the room Echo's keyboard takes is still to come (``TypingZoom/roomWait``): never
/// its motion, which starts at once toward where it rests in the room as it is and is sent on, at the speed it has, as
/// the room comes; only, past Fit, its ask of the Mac for where it rests, made as soon as that room has come, or once
/// the wait runs out, so it never asks for a room about to change. Any other zoom asks at once. Times are on the
/// refreshes' clock, in seconds. Pure.
nonisolated struct ZoomWaits: Equatable {
  /// When the Mac is asked for where the zoom rests, at the latest; nil once asked, and for one that asks at once.
  private(set) var ask: Double?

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
    var made = ZoomWaits()
    made.ask = typing && roomComing && pastFit ? now + TypingZoom.roomWait : nil
    return made
  }

  /// Whether the Mac is asked as the zoom starts, rather than once the room has come.
  var asksAtOnce: Bool {
    ask == nil
  }

  /// A refresh at `time` steps the zoom: the Mac is asked now where it waits to be and the room has come, or the wait
  /// has run out.
  ///
  /// - Parameters:
  ///   - time: When the refresh shows.
  ///   - roomComing: Whether the room Echo's keyboard takes is still to come.
  /// - Returns: Whether the Mac is asked now.
  mutating func step(at time: Double, roomComing: Bool) -> Bool {
    guard let due = ask, time >= due || !roomComing else {
      return false
    }
    ask = nil
    return true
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
