import EchoUI
import QuartzCore

extension CALayer {
  // The key a fade in is under.
  private static let fadeIn = "fadeIn"

  /// Changes layers at once, without the implicit animations a layer's changes get.
  ///
  /// - Parameter change: The changes.
  package static func atOnce(_ change: () -> Void) {
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    change()
    CATransaction.commit()
  }

  /// Fades the layer in to full on the cross-fade's time and curve, in place of a fade in under way.
  ///
  /// - Parameters:
  ///   - start: The opacity it fades from; nil for the one it shows at now.
  ///   - done: Told as the fade ends, or is ended.
  package func fadeIn(from start: Float? = nil, done: (() -> Void)? = nil) {
    let fade = CABasicAnimation(keyPath: #keyPath(CALayer.opacity))
    fade.fromValue = start ?? presentation()?.opacity ?? opacity
    fade.toValue = Float(1)
    fade.duration = Motion.crossFade
    fade.timingFunction = CAMediaTimingFunction(
      controlPoints: Float(Motion.curve.0),
      Float(Motion.curve.1),
      Float(Motion.curve.2),
      Float(Motion.curve.3)
    )
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    CATransaction.setCompletionBlock(done)
    opacity = 1
    add(fade, forKey: Self.fadeIn)
    CATransaction.commit()
  }

  /// Ends a fade in under way, leaving the layer as it is set.
  package func endFadeIn() {
    removeAnimation(forKey: Self.fadeIn)
  }
}
