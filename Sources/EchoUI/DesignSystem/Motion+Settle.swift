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
}
