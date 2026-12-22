import EchoLink
import EchoViewer

/// Where a visit to another Mac has got to, as the main window shows it.
package enum VisitPhase: Equatable {
  /// Reaching it.
  case connecting
  /// Both people compare this code; `matched` once the person here said it matches. With no code, the Mac's own
  /// code was scanned, which stands for the comparison, and only the person there is waited on.
  case waiting(PairingCode?, matched: Bool)
  /// In.
  case connected(Watching)
  /// The link dropped; trying again, with the last state.
  case reconnecting(Watching)
  /// It ended, and why.
  case ended(ViewerEnding)

  /// Whether it is pairing: the code being compared, or the other Mac asking its person to allow this device.
  package var isPairing: Bool {
    guard case .waiting = self else {
      return false
    }
    return true
  }
}
