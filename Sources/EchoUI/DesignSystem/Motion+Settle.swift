import SwiftUI

extension Motion {
  /// What the window stands for the picture's zoom on iOS, as its card, moving with the picture as the zoom settles:
  /// the picture's own spring (``zoomSettle``), so the two travel as one. With Reduce Motion the picture cross-fades
  /// to its new zoom and the window takes it at once.
  public static let zoomSettleSpring = Animation.spring(duration: zoomSettle, bounce: .zero)
}
