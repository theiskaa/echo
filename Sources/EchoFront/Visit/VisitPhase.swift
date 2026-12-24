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

  /// Whether the visit ended with nobody there: nothing ever answered, or nothing did in all the tries after its link
  /// dropped; also with Tailscale off here, as only a Mac on this network could have answered.
  package var foundNobody: Bool {
    switch self {
    case .ended(.cantReach), .ended(.tailscaleOff): true
    default: false
    }
  }

  /// Whether the visit ended with nobody answering as it was opened, or opened again after it ended; never one whose
  /// link dropped, which is tried again for a while first.
  package var isUnanswered: Bool {
    foundNobody && self != .ended(.cantReach(afterDrop: true))
  }
}
