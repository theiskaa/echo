import CoreGraphics
import Foundation

/// What a finger on ⌘ in a middle of the keys row that scrolls did, as the device's slide beside the key's button tells
/// it (``KeyRowSlideFeed``): its points in the window as the device tells it, in the row's room as the middle hears it.
public enum KeyRowSlideChange: Equatable, Sendable {
  /// It stayed for the key's hold, timed from its landing: where it landed, and where it is now.
  case held(landing: CGPoint, now: CGPoint)
  /// It moved, once held.
  case moved(CGPoint)
  /// It lifted, once held: where it lifted.
  case lifted(CGPoint)
  /// The system took it, once held.
  case taken
}
