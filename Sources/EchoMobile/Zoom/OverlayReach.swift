import CoreGraphics
import EchoUI

/// Where a finger reaches a control drawn over the picture, the zoom hint or the map: its frame, grown about its middle
/// to at least ``ZoomHintLook/reach`` each way, so a small one is still easy to hit, its look unchanged. Pure.
nonisolated enum OverlayReach {
  /// The frame a finger reaches the control in.
  ///
  /// - Parameter frame: The control's frame as it draws.
  /// - Returns: The frame, at least ``ZoomHintLook/reach`` across and down.
  static func frame(_ frame: CGRect) -> CGRect {
    let least = ZoomHintLook.reach
    return frame.insetBy(dx: min(.zero, (frame.width - least) / 2), dy: min(.zero, (frame.height - least) / 2))
  }
}
