import EchoWire

/// A display the person switched to, until the start of its newest viewport answers it: each viewport goes out
/// numbered, and the Mac names in each start the viewport it was started for, so a start of an earlier one, of this
/// display or another, never counts, as when a slow link brings B's first start after C and B were asked again. A
/// switch none of whose viewports went out is over once the display asked is the one the Mac shows and has drawn:
/// nothing was asked of the Mac, so nothing of it is on the way. Pure.
package struct DisplaySwitch: Equatable, Sendable {
  /// The display asked for.
  package var display: UInt32
  /// The ask of the last viewport that went out to the Mac since the switch; nil while none went out.
  package private(set) var ask: UInt32?

  /// Creates a switch to `display`.
  ///
  /// - Parameters:
  ///   - display: The display asked for.
  ///   - ask: The ask of the last viewport of a switch still on its way, as it went out; nil for none.
  package init(to display: UInt32, ask: UInt32? = nil) {
    self.display = display
    self.ask = ask
  }

  /// A viewport went out to the Mac.
  ///
  /// - Parameter ask: Its number in the session.
  package mutating func told(_ ask: UInt32) {
    self.ask = ask
  }

  /// Whether a start answered it: one the Mac started for its last viewport or a later one. Asks are compared as
  /// serial numbers, as they go on past their largest.
  ///
  /// - Parameter start: The Mac's last start; nil before any.
  /// - Returns: Whether it did.
  package func answered(by start: StreamStarted?) -> Bool {
    guard let ask, let start else {
      return false
    }
    return Int32(bitPattern: start.answers &- ask) >= 0
  }

  /// Whether a start of the display asked for answered it: until one does, the switch is still on its way, whatever a
  /// start of another display answers, as one the Mac made for an earlier viewport that was told after its number.
  ///
  /// - Parameter start: The Mac's last start; nil before any.
  /// - Returns: Whether it did.
  package func settled(by start: StreamStarted?) -> Bool {
    start?.display == display && answered(by: start)
  }

  /// Whether it is over: a start of the display asked for answers it, or none of its viewports went out and the
  /// display asked is the one the Mac shows and has drawn.
  ///
  /// - Parameters:
  ///   - start: The Mac's last start; nil before any.
  ///   - drawn: The display of the picture last drawn, once its start said; nil for none.
  /// - Returns: Whether it is.
  package func isOver(start: StreamStarted?, drawn: UInt32?) -> Bool {
    guard start?.display == display else {
      return false
    }
    return answered(by: start) || ask == nil && drawn == display
  }
}
