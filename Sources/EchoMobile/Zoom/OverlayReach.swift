import CoreGraphics
import EchoUI

/// Where a finger reaches a control drawn over the picture, the zoom hint or the map: its frame, grown about its middle
/// to at least ``ZoomHintLook/reach`` each way, so a small one is still easy to hit, its look unchanged, and moved back
/// inside the stage where growing took it past an edge, so all of it can be touched. Pure.
nonisolated enum OverlayReach {
  /// The frame a finger reaches the control in.
  ///
  /// - Parameters:
  ///   - frame: The control's frame as it draws.
  ///   - room: What can be touched around it, as the stage; nil for no edge.
  /// - Returns: The frame, at least ``ZoomHintLook/reach`` across and down, inside `room` as far as it fits.
  static func frame(_ frame: CGRect, in room: CGRect? = nil) -> CGRect {
    let least = ZoomHintLook.reach
    let grown = frame.insetBy(dx: min(.zero, (frame.width - least) / 2), dy: min(.zero, (frame.height - least) / 2))
    guard let room else {
      return grown
    }
    let x = min(max(grown.minX, room.minX), room.maxX - grown.width)
    let y = min(max(grown.minY, room.minY), room.maxY - grown.height)
    return CGRect(origin: CGPoint(x: x, y: y), size: grown.size)
  }
}
