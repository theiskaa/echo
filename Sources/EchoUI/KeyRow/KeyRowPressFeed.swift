import SwiftUI

/// Where a finger meets the keys row's keys pressed as they are touched (``KeyRowPressing``): each key says where it
/// stands while it shows, and the device's watch of every finger on the window, which the device brings, asks whether a
/// finger landed on one and tells what each finger did. SwiftUI's own gestures wait near the screen's foot until the
/// system knows a touch is not its swipe home, which holds a key down to most of a second; the device's watch hears the
/// finger as it lands. Each finger stays with the key it landed on, so one can hold ⌘ while another presses an arrow.
/// Points are the window's.
@MainActor
public final class KeyRowPressFeed {
  // The keys showing: where each stands, in the window, and where its changes go.
  private var keys: [UUID: (frame: CGRect, tell: (KeyRowPressChange) -> Void)] = [:]
  // The fingers down on a key: which key, and where they landed.
  private var fingers: [AnyHashable: (key: UUID, landing: CGPoint)] = [:]

  /// Creates the feed, with no key.
  public init() {}

  /// Whether a finger landing at a point lands on a key.
  ///
  /// - Parameter point: Where it lands, in the window.
  /// - Returns: Whether it is on a key.
  public func takes(_ point: CGPoint) -> Bool {
    key(at: point) != nil
  }

  /// A finger landed: the key under it is pressed, unless another finger already holds it.
  ///
  /// - Parameters:
  ///   - finger: The finger, the same through its lift.
  ///   - point: Where it landed, in the window.
  public func land(_ finger: AnyHashable, at point: CGPoint) {
    guard let key = key(at: point), !fingers.values.contains(where: { $0.key == key }) else {
      return
    }
    fingers[finger] = (key, point)
    keys[key]?.tell(.landed(point))
  }

  /// A finger on a key moved.
  ///
  /// - Parameters:
  ///   - finger: The finger.
  ///   - point: Where it is now, in the window.
  public func move(_ finger: AnyHashable, to point: CGPoint) {
    guard let (key, landing) = fingers[finger] else {
      return
    }
    keys[key]?.tell(.moved(point, CGSize(width: point.x - landing.x, height: point.y - landing.y)))
  }

  /// A finger on a key lifted.
  ///
  /// - Parameter finger: The finger.
  public func lift(_ finger: AnyHashable) {
    guard let (key, _) = fingers.removeValue(forKey: finger) else {
      return
    }
    keys[key]?.tell(.lifted)
  }

  /// The system took a finger on a key, as for the swipe home.
  ///
  /// - Parameter finger: The finger.
  public func take(_ finger: AnyHashable) {
    guard let (key, _) = fingers.removeValue(forKey: finger) else {
      return
    }
    keys[key]?.tell(.taken)
  }

  /// A key shows, or moved: where it stands, and where its changes go.
  ///
  /// - Parameters:
  ///   - key: The key, the same while it shows.
  ///   - frame: Where it stands, in the window.
  ///   - tell: Where its changes go.
  func show(_ key: UUID, at frame: CGRect, tell: @escaping (KeyRowPressChange) -> Void) {
    keys[key] = (frame, tell)
  }

  /// A key went, or can't be touched now: its finger is taken, so it never stays down.
  func hide(_ key: UUID) {
    guard let removed = keys.removeValue(forKey: key) else {
      return
    }
    for (finger, press) in fingers where press.key == key {
      fingers[finger] = nil
      removed.tell(.taken)
    }
  }

  // The key standing at a point.
  private func key(at point: CGPoint) -> UUID? {
    keys.first { $0.value.frame.contains(point) }?.key
  }
}
