import EchoLink
import EchoViewer

/// The code a visit began with, scanned off the Mac's screen, as the visit's endings say what to do next.
package struct ScannedCode: Equatable {
  /// Whether the code is all this device knows the Mac by: it isn't paired with it.
  package var isNew: Bool
  /// Whether the visit still holds the code, so it can be tried again.
  package var isGood: Bool

  /// Creates the code's facts.
  package init(isNew: Bool, isGood: Bool) {
    self.isNew = isNew
    self.isGood = isGood
  }

  /// Whether a visit keeps its code after it ended: only when nobody answered, so the code was never used, and only
  /// within the minute a code is good for from the read. After any other ending the code is used or can't help, and
  /// is let go.
  ///
  /// - Parameters:
  ///   - ending: Why the visit ended.
  ///   - age: How long ago the code was read.
  /// - Returns: Whether the code is kept, to be tried again.
  package static func isKept(after ending: ViewerEnding, age: Duration) -> Bool {
    switch ending {
    case .cantReach(afterDrop: false), .tailscaleOff:
      age < Invites.lasting
    default:
      false
    }
  }
}
