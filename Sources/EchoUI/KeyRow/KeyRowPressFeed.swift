import SwiftUI

/// Where a finger meets the keys row's keys pressed as they are touched (``KeyRowPressing``): each key says where it
/// stands while it shows, and the device's watch of every finger on the window, which the device brings, asks whether a
/// finger landed on one and tells what each finger did. SwiftUI's own gestures wait near the screen's foot until the
/// system knows a touch is not its swipe home, which holds a key down to most of a second; the device's watch hears the
/// finger as it lands. Each finger stays with the key it landed on, so one can hold ⌘ while another presses an arrow. A
/// key that takes its press back lets go of a finger that slides off it, past its slack, a button's
/// (``KeyRowLayout/slack``) for most, and is pressed anew as the finger slides back on. Points are the window's.
@MainActor
public final class KeyRowPressFeed {
  /// Where the keys stand now; nil while none show. The page says so, as keys that left may not know it: SwiftUI tells
  /// them where they stand while they travel, but may tell them nothing while they only fade, as with Reduce Motion.
  /// They stand on, out of sight, till the move that takes them comes to rest, most of a second later, and take no
  /// finger meanwhile.
  var home: KeysHome? = .row
  // The keys showing: which of the keys' places each is in, where it stands, in the window, how far past it a finger
  // may slide before it takes its press back, nil where it never does, and where its changes go.
  private var keys: [UUID: (home: KeysHome, frame: CGRect, slack: CGFloat?, tell: (KeyRowPressChange) -> Void)] = [:]
  // The fingers down on a key: which key, where they landed, and whether they slid off it.
  private var fingers: [AnyHashable: (key: UUID, landing: CGPoint, isOff: Bool)] = [:]

  /// Creates the feed, with no key.
  public init() {}

  /// Whether a finger landing at a point lands on a key.
  ///
  /// - Parameter point: Where it lands, in the window.
  /// - Returns: Whether it is on a key.
  public func takes(_ point: CGPoint) -> Bool {
    key(at: point) != nil
  }

  /// A finger landed: the key under it is pressed, unless another finger already holds it. One that slid off the key
  /// holds it no more, and is forgotten as this one takes it.
  ///
  /// - Parameters:
  ///   - finger: The finger, the same through its lift.
  ///   - point: Where it landed, in the window.
  public func land(_ finger: AnyHashable, at point: CGPoint) {
    guard let key = key(at: point), !fingers.values.contains(where: { $0.key == key && !$0.isOff }) else {
      return
    }
    fingers = fingers.filter { $0.value.key != key }
    fingers[finger] = (key, point, false)
    keys[key]?.tell(.landed(point))
  }

  /// A finger on a key moved: off a key that takes its press back, the key lets it go, and back on it lands anew.
  ///
  /// - Parameters:
  ///   - finger: The finger.
  ///   - point: Where it is now, in the window.
  public func move(_ finger: AnyHashable, to point: CGPoint) {
    guard let (key, landing, wasOff) = fingers[finger], let shown = keys[key] else {
      return
    }
    let slack = shown.slack ?? KeyRowLayout.slack
    let reach = shown.frame.insetBy(dx: -slack, dy: -slack)
    let isOff = (shown.slack != nil || wasOff) && !reach.contains(point)
    fingers[finger]?.isOff = isOff
    if isOff != wasOff {
      shown.tell(isOff ? .taken : .landed(point))
    } else if !isOff {
      shown.tell(.moved(point, CGSize(width: point.x - landing.x, height: point.y - landing.y)))
    }
  }

  /// A finger on a key lifted: off a key that let it go, that is nothing.
  ///
  /// - Parameter finger: The finger.
  public func lift(_ finger: AnyHashable) {
    guard let (key, _, isOff) = fingers.removeValue(forKey: finger), !isOff else {
      return
    }
    keys[key]?.tell(.lifted)
  }

  /// The system took a finger on a key, as for the swipe home.
  ///
  /// - Parameter finger: The finger.
  public func take(_ finger: AnyHashable) {
    guard let (key, _, _) = fingers.removeValue(forKey: finger) else {
      return
    }
    keys[key]?.tell(.taken)
  }

  /// A key shows, or moved: where it stands, and where its changes go.
  ///
  /// - Parameters:
  ///   - key: The key, the same while it shows.
  ///   - home: Which of the keys' places it is in.
  ///   - frame: Where it stands, in the window.
  ///   - slack: How far past it a finger may slide before it takes its press back; nil where it never does.
  ///   - tell: Where its changes go.
  func show(
    _ key: UUID,
    in home: KeysHome,
    at frame: CGRect,
    slack: CGFloat?,
    tell: @escaping (KeyRowPressChange) -> Void
  ) {
    keys[key] = (home, frame, slack, tell)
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

  // The key standing at a point, where the keys stand now.
  private func key(at point: CGPoint) -> UUID? {
    keys.first { $0.value.home == home && $0.value.frame.contains(point) }?.key
  }
}
