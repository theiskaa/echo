import CoreGraphics

@testable import EchoMobile

/// What a test hears of haptics: each played, with its strength, and each readied, in order.
@MainActor
final class HapticsHeard {
  /// The haptics played.
  private(set) var played: [Haptic] = []
  /// The strength of each played.
  private(set) var strengths: [CGFloat] = []
  /// The haptics readied.
  private(set) var prepared: [Haptic] = []

  /// The player that plays to it.
  var player: HapticPlayer {
    HapticPlayer(
      prepare: { [weak self] in self?.prepared.append($0) },
      play: { [weak self] haptic, strength in
        self?.played.append(haptic)
        self?.strengths.append(strength)
      }
    )
  }

  /// Forgets what was heard so far.
  func forget() {
    played = []
    strengths = []
    prepared = []
  }
}
