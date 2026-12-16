import EchoHost
import Observation

@testable import EchoApp

/// The app's sessions as an update sees them, set by a test.
@MainActor
@Observable
final class FakeSessions {
  /// Whether no session is open.
  var idle = true
  /// Whether the person is at this Mac.
  var present = true
  /// Whether this Mac is shared.
  var sharing = false
  /// How long since anyone last touched this Mac.
  @ObservationIgnored var untouched = Duration.zero
  /// What closing answers.
  var answer = IdleAnswer.closed
  /// How many times Echo was closed, and opened again.
  private(set) var closes = 0
  private(set) var resumes = 0
  /// What was handed over, each time an install committed.
  private(set) var handedOver: [HandoffSharing] = []
  @ObservationIgnored var closing: () async -> Void = {}

  /// The gate over these sessions.
  var gate: SessionGate {
    SessionGate(
      isIdle: { self.idle },
      isPresent: { self.present },
      isSharing: { self.sharing },
      untouchedFor: { self.untouched },
      close: {
        self.closes += 1
        await self.closing()
        return self.answer
      },
      resume: { self.resumes += 1 },
      handOver: {
        let handed = HandoffSharing(chosen: self.sharing, serving: self.sharing)
        self.handedOver.append(handed)
        return handed
      }
    )
  }
}
