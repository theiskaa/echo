import SwiftUI

/// Where the device's slide on ⌘ in a middle of the keys row that scrolls meets the key: the key says where it stands
/// while it shows there, and the device's own gesture beside its button, which the device brings, asks whether a
/// finger landed on it and tells what the finger did (``KeyRowSlideChange``). The gesture times the key's hold from the
/// landing, lets the scroll take the finger as any key there does and stays on it past the button's edge. As a phone
/// turns the key stands in two places for a moment, the row's and the rail's: a finger lands on the one the keys are
/// in now, and one already down stays with the one it landed on. Points are the window's.
@MainActor
public final class KeyRowSlideFeed {
  /// Where the keys stand now, as ``KeyRowPressFeed/home``.
  var home: KeysHome? = .row
  // The key's places while they show: which of the keys' places each is in, where it stands, in the window, and where
  // its changes go.
  private var places: [UUID: (home: KeysHome, frame: CGRect, tell: (KeyRowSlideChange) -> Void)] = [:]
  // The place the last finger landed on.
  private var touched: UUID?

  /// Creates the feed, with no key.
  public init() {}

  /// A finger landed: whether it is on the key, which it then stays with.
  ///
  /// - Parameter point: Where it landed, in the window.
  /// - Returns: Whether it is on the key.
  public func lands(at point: CGPoint) -> Bool {
    guard let place = places.first(where: { $0.value.home == home && $0.value.frame.contains(point) }) else {
      return false
    }
    touched = place.key
    return true
  }

  /// Tells the key what the finger did.
  ///
  /// - Parameter change: What it did, its points in the window.
  public func tell(_ change: KeyRowSlideChange) {
    guard let touched else {
      return
    }
    places[touched]?.tell(change)
  }

  /// The key shows in a place, or moved there: where it stands, and where its changes go.
  ///
  /// - Parameters:
  ///   - place: The place, the same while the key shows there.
  ///   - home: Which of the keys' places it is in.
  ///   - frame: Where it stands, in the window.
  ///   - tell: Where its changes go.
  func show(_ place: UUID, in home: KeysHome, at frame: CGRect, tell: @escaping (KeyRowSlideChange) -> Void) {
    places[place] = (home, frame, tell)
  }

  /// The key went from a place: its finger there is taken, so it never stays down.
  func hide(_ place: UUID) {
    places.removeValue(forKey: place)?
      .tell(.taken)
  }
}
