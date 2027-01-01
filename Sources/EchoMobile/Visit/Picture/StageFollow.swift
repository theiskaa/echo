import CoreGraphics
import EchoFront

/// A zoom that fingers or a trackpad move: where it stands, and what a pinch asks for as it moves it. Pure.
nonisolated struct StageFollow {
  /// The zoom as it shows.
  var pinch: PicturePinch
  /// What moves it, where that is a pinch; nil for a scroll with ⌘ or one finger's drag.
  var hand: PinchHand?
  /// When it plays its light tap as it moves.
  var tick = ZoomTick()
  /// Whether it shows the picture smaller than the glass it fills (``PinchOut``).
  var isSmaller = false

  /// Whether a pinch asks to leave full screen, by all its fingers did, shown yet or not (``PinchOut``); never a scroll
  /// with ⌘ or one finger's zoom.
  ///
  /// - Parameter fit: The zoom that fills the glass.
  /// - Returns: Whether it does.
  func leaves(fit: CGFloat) -> Bool {
    hand.map { PinchOut.leaves(from: pinch.from, asked: pinch.asked(at: $0.spread), fit: fit) } ?? false
  }
}
