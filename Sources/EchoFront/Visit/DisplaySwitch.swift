/// A display the person switched to, until a start of the Mac's answers it. A start doesn't say which ask it answers,
/// so one counts once it comes after the last viewport that went out to the Mac since the switch, and is of the
/// display asked for. A switch none of whose viewports went out is over once the display asked is the one the Mac
/// shows and has drawn: nothing was asked of the Mac, so nothing of it is on the way. Pure.
package struct DisplaySwitch: Equatable, Sendable {
  /// The display asked for.
  package var display: UInt32
  /// How many pictures the session's Mac had said it started as a viewport last went out since the switch; nil while
  /// none went out.
  package private(set) var toldAt: Int?

  /// Creates a switch to `display`.
  ///
  /// - Parameters:
  ///   - display: The display asked for.
  ///   - toldAt: The starts the Mac had said as a viewport of a switch still on its way last went out; nil for none.
  package init(to display: UInt32, toldAt: Int? = nil) {
    self.display = display
    self.toldAt = toldAt
  }

  /// A viewport went out to the Mac.
  ///
  /// - Parameter starts: How many pictures the session's Mac had said it started by then.
  package mutating func told(after starts: Int) {
    toldAt = starts
  }

  /// Whether a start answered it: one after the last viewport that went out.
  ///
  /// - Parameter starts: How many pictures the session's Mac has said it started.
  /// - Returns: Whether one did.
  package func answered(by starts: Int) -> Bool {
    toldAt.map { starts > $0 } ?? false
  }

  /// Whether it is over: a start after its last viewport is of the display asked for, or none of its viewports went
  /// out and the display asked is the one the Mac shows and has drawn.
  ///
  /// - Parameters:
  ///   - starts: How many pictures the session's Mac has said it started.
  ///   - started: The display the Mac's last start is of; nil before any.
  ///   - drawn: The display of the picture last drawn, once its start said; nil for none.
  /// - Returns: Whether it is.
  package func isOver(starts: Int, started: UInt32?, drawn: UInt32?) -> Bool {
    guard started == display else {
      return false
    }
    return answered(by: starts) || toldAt == nil && drawn == display
  }
}
