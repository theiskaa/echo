import CoreGraphics
import Foundation

/// When a pinch plays its light tap: as it passes 100% either way, and as it first meets either end. Passing 100% plays
/// again only once the zoom has gone more than 2% from 100%, so fingers resting on it don't buzz; meeting an end, only
/// once it has left that end. Pure.
nonisolated struct ZoomTick {
  // How far from 100%, in log zoom, the zoom goes before passing it plays again.
  private static let rearm: CGFloat = log(1.02)

  // Which side of 100% the zoom was last on, once known; whether passing it plays; whether it rests at an end.
  private var above: Bool?
  private var armed = true
  private var atEnd = false

  /// The pinch shows `value` now: whether a tap plays.
  ///
  /// - Parameters:
  ///   - value: The size shown.
  ///   - least: The least size, Fit.
  ///   - most: The most size.
  /// - Returns: Whether it plays.
  mutating func shows(_ value: CGFloat, least: CGFloat, most: CGFloat) -> Bool {
    let distance = abs(log(value))
    let side = value > 1
    let passed = above.map { $0 != side } ?? false
    above = side
    var plays = false
    if passed, armed, least < 1 {
      plays = true
      armed = false
    } else if distance > Self.rearm {
      armed = true
    }
    let end = value <= least || value >= most
    if end, !atEnd {
      plays = true
    }
    atEnd = end
    return plays
  }
}
