import CoreGraphics
import EchoUI

/// The way a finger points on a Mac the person never picked one for, worked out from the window the first time a visit
/// asks and kept for the visit: Touch where the window's shorter side leaves a finger room for the Mac's targets,
/// Trackpad where it doesn't. It asks the window, never the device, so every iPad's full window comes out Touch in
/// either orientation, a phone's and a folded Duo's Trackpad, and a window made very small in Stage Manager Trackpad,
/// as its targets are small too. The person's pick for the Mac always wins. Pure.
nonisolated struct TouchModeDefault {
  /// The shorter side, in points, from which a window opens in Touch: under every iPad's full window, 744 on an iPad
  /// mini, and over every phone's, 440 at most.
  static let roomy: CGFloat = 600

  private var worked: TouchMode?

  /// The mode for this visit.
  ///
  /// - Parameters:
  ///   - window: The window's size, in points.
  ///   - picked: The person's pick for this Mac, if they made one.
  /// - Returns: The mode.
  mutating func mode(window: CGSize, picked: TouchMode?) -> TouchMode {
    if let picked {
      return picked
    }
    let mode = worked ?? (min(window.width, window.height) >= Self.roomy ? .touch : .trackpad)
    worked = mode
    return mode
  }
}
