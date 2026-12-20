import SwiftUI

/// Where the device's slide on ⌘ in a middle of the keys row that scrolls meets the key: the key says where it stands
/// while it shows there, and the device's own gesture beside its button, which the device brings, asks whether a
/// finger landed on it and tells what the finger did (``KeyRowSlideChange``). The gesture times the key's hold from the
/// landing, lets the scroll take the finger as any key there does and stays on it past the button's edge. Points are
/// the window's.
@MainActor
public final class KeyRowSlideFeed {
  // The key that slides, while it shows: where it stands, in the window, and where its changes go.
  private var key: (frame: CGRect, tell: (KeyRowSlideChange) -> Void)?

  /// Creates the feed, with no key.
  public init() {}

  /// Whether a finger landing at a point lands on the key.
  ///
  /// - Parameter point: Where it lands, in the window.
  /// - Returns: Whether it is on the key.
  public func takes(_ point: CGPoint) -> Bool {
    key?.frame.contains(point) == true
  }

  /// Tells the key what the finger did.
  ///
  /// - Parameter change: What it did, its points in the window.
  public func tell(_ change: KeyRowSlideChange) {
    key?.tell(change)
  }

  /// The key shows, or moved: where it stands, and where its changes go.
  ///
  /// - Parameters:
  ///   - frame: Where it stands, in the window.
  ///   - tell: Where its changes go.
  func show(at frame: CGRect, tell: @escaping (KeyRowSlideChange) -> Void) {
    key = (frame, tell)
  }

  /// The key went.
  func hide() {
    key = nil
  }
}
