import CoreGraphics

/// Whether a room is roomy: its shorter side leaves a finger room for the Mac's targets. Every iPad's full window is,
/// 744 points on an iPad mini, and so is the open Duo; no phone's is, 440 at most, nor the folded Duo's. A roomy room
/// opens in Touch as the room says (``TouchModeDefault``), and held upright over a pad its picture places Trackpad
/// mode's pointer (``TrackpadSpot``). Pure.
nonisolated enum RoomyRoom {
  /// The shorter side, in points, from which a room is roomy.
  static let side: CGFloat = 600

  /// Whether a room is roomy.
  ///
  /// - Parameter room: The room's size, in points.
  /// - Returns: Whether its shorter side reaches ``side``.
  static func holds(_ room: CGSize) -> Bool {
    min(room.width, room.height) >= side
  }
}
