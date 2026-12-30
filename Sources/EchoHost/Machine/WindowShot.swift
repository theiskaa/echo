import CoreGraphics
import EchoWire

/// The size a window is captured at for a viewer that asked: the whole of it, at its own shape, as wide as was asked
/// but never above its own pixels; and how much of its top is kept, to the shape asked. Pure.
struct WindowShot: Equatable {
  /// The pixels the whole window is captured in, across.
  let width: Int
  /// The pixels the whole window is captured in, down.
  let height: Int
  /// The rows kept, from its top.
  let kept: Int

  /// Works it out; nil for a window of no size.
  ///
  /// - Parameters:
  ///   - window: The window's size in points.
  ///   - scale: Its display's pixels to a point.
  ///   - wanted: What the viewer asked.
  init?(of window: CGSize, scale: CGFloat, for wanted: WindowPictureWanted) {
    guard window.width > 0, window.height > 0, scale > 0 else {
      return nil
    }
    let own = window.width * scale
    let width = min(CGFloat(wanted.width), own.rounded())
    let height = window.height * width / window.width
    let kept = width * CGFloat(wanted.height) / CGFloat(wanted.width)
    self.width = max(1, Int(width))
    self.height = max(1, Int(height.rounded()))
    self.kept = min(self.height, max(1, Int(kept.rounded())))
  }
}
