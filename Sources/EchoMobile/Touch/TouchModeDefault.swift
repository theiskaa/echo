import CoreGraphics

/// The way a finger points on a Mac the person never picked one for: the way they chose for every such Mac in Settings,
/// Trackpad until they choose (``TouchMode/preferred(kept:)``), or, while they leave it to Echo with Automatically, the
/// way the picture's room says, worked out the first time a visit asks and kept for the visit: Touch where the room's
/// shorter side leaves a finger room for the Mac's targets, Trackpad where it doesn't. It asks the room, never the
/// device, so every iPad's full window comes out Touch in either orientation, a phone's and a folded Duo's Trackpad,
/// and a window made very small in Stage Manager Trackpad, as its targets are small too. The person's pick for the Mac
/// always wins. Pure.
nonisolated struct TouchModeDefault {
  /// The shorter side, in points, from which a room opens in Touch: under every iPad's full window, 744 on an iPad
  /// mini, and over every phone's, 440 at most.
  private static let roomy: CGFloat = 600

  private var worked: TouchMode?

  /// The mode for this visit.
  ///
  /// - Parameters:
  ///   - room: The picture's room, in points.
  ///   - picked: The person's pick for this Mac, if they made one.
  ///   - preferred: The way the person chose in Settings for every Mac they picked none for; nil for the room's.
  /// - Returns: The mode.
  mutating func mode(room: CGSize, picked: TouchMode?, preferred: TouchMode?) -> TouchMode {
    if let picked {
      return picked
    }
    if let preferred {
      return preferred
    }
    let mode = worked ?? (min(room.width, room.height) >= Self.roomy ? .touch : .trackpad)
    worked = mode
    return mode
  }
}
