import AppKit
import EchoUI
import QuartzCore

extension NSView {
  /// Stops the opacity animation under `key` from wherever it stands, and eases the view from there to `alpha` on the
  /// strong curve, never past it; with none running, the view takes `alpha` at once.
  ///
  /// - Parameters:
  ///   - key: The running animation's key.
  ///   - alpha: Where the view comes to rest.
  func settle(_ key: String, to alpha: CGFloat) {
    wantsLayer = true
    if let layer, layer.animation(forKey: key) != nil {
      let now = layer.presentation()?.opacity ?? Float(alphaValue)
      layer.removeAnimation(forKey: key)
      let settle = CABasicAnimation(keyPath: "opacity")
      settle.fromValue = now
      settle.toValue = Float(alpha)
      settle.duration = Motion.glyphSettle
      settle.timingFunction = .strong
      layer.add(settle, forKey: nil)
    }
    alphaValue = alpha
  }
}
