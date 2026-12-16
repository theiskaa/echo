import CoreGraphics
import Foundation

/// A trackpad's pinch as the picture reads it, step by step: how far the fingers have spread since they landed, each
/// step's magnification growing it by that share, and how fast it grows, in log zoom a second, eased over the last
/// steps so one late step doesn't throw the speed it is let go at. Pure.
nonisolated struct PinchReading: Equatable {
  /// How far the fingers have spread since they landed: 1 for not at all.
  private(set) var spread: CGFloat = 1
  /// How fast the spread grows now, in log zoom a second; less than zero as it closes.
  private(set) var speed: CGFloat = .zero
  // When the last step came, in seconds.
  private var time: TimeInterval?
  // How much each new step's speed counts against the speed before it.
  private static let weight: CGFloat = 0.5
  // Steps further apart than this, in seconds, tell no speed: the fingers rested between them.
  private static let rest: TimeInterval = 0.1

  /// Creates the reading as the fingers land.
  ///
  /// - Parameter time: When, in seconds.
  init(at time: TimeInterval) {
    self.time = time
  }

  /// A step of the pinch came.
  ///
  /// - Parameters:
  ///   - magnification: The share the step grows the spread by, as a trackpad's event says it.
  ///   - time: When, in seconds.
  mutating func step(_ magnification: CGFloat, at time: TimeInterval) {
    let grown = max(1 + magnification, .leastNonzeroMagnitude)
    spread *= grown
    defer {
      self.time = time
    }
    guard let last = self.time else {
      return
    }
    let gap = time - last
    guard gap > 0, gap < Self.rest else {
      speed = .zero
      return
    }
    let now = log(grown) / CGFloat(gap)
    speed = speed * (1 - Self.weight) + now * Self.weight
  }

  /// How fast it goes as the fingers lift at `time`: none where they rested before lifting.
  ///
  /// - Parameter time: When they lifted, in seconds.
  /// - Returns: The speed, in log zoom a second.
  func speed(liftedAt time: TimeInterval) -> CGFloat {
    guard let last = self.time, time - last < Self.rest else {
      return .zero
    }
    return speed
  }
}
