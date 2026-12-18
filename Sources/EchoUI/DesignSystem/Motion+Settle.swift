import SwiftUI

extension Motion {
  /// What the window stands for the picture's zoom on iOS, as its card, moving with the picture as the zoom settles:
  /// the picture's own spring, of the response its settle chose (``zoomSettle``, ``zoomSnap``), so the two travel as
  /// one. With Reduce Motion the picture cross-fades to its new zoom and the window takes it at once.
  ///
  /// - Parameter response: The settle's response, in seconds.
  /// - Returns: The spring.
  public static func zoomSettleSpring(_ response: Double) -> Animation {
    .spring(duration: response, bounce: .zero)
  }

  /// The shortest and longest time a pinch let through after its fingers moved takes to catch up what they did since
  /// they landed, in seconds: matched to the time they take to spread as far again, so the picture gains on them at
  /// about their own speed; never under 50 ms, six frames at 120 a second, which a gentle start shows as a glide, nor
  /// past 150 ms, past which it would trail the fingers.
  public static let pinchCatchUp = 0.05...0.15
}
