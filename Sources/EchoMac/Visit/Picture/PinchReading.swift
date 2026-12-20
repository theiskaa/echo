import CoreGraphics
import Foundation

/// A trackpad's pinch as the picture reads it, step by step: how far the fingers have spread since they landed, each
/// step's magnification growing it by that share, and how fast it grows, in log zoom a second, over the last stretch of
/// time rather than the last few steps, so one late step doesn't throw the speed it is let go at, and a trackpad that
/// sends its steps more often lets the same pinch go at the same speed. Pure.
nonisolated struct PinchReading: Equatable {
  /// How far the fingers had spread at a step of the pinch.
  private struct Mark: Equatable {
    /// When, in seconds.
    var time: TimeInterval
    /// The log of the spread then.
    var level: CGFloat
  }

  /// How far the fingers have spread since they landed: 1 for not at all.
  private(set) var spread: CGFloat = 1
  /// How fast the spread grows now, in log zoom a second; less than zero as it closes.
  private(set) var speed: CGFloat = .zero
  // The steps within the stretch the speed is read over, and the last before it, the oldest first.
  private var marks: [Mark]
  // The stretch of time the speed is read over, in seconds: four of a trackpad's steps at 120 a second, two at 60. Its
  // lag, half of it, is that of the 50% weight per step it replaces at 60 steps a second, at any rate.
  private static let stretch: TimeInterval = 0.04
  // Steps further apart than this, in seconds, tell no speed: the fingers rested between them.
  private static let rest: TimeInterval = 0.1

  /// Creates the reading as the fingers land.
  ///
  /// - Parameter time: When, in seconds.
  init(at time: TimeInterval) {
    marks = [Mark(time: time, level: .zero)]
  }

  /// A step of the pinch came.
  ///
  /// - Parameters:
  ///   - magnification: The share the step grows the spread by, as a trackpad's event says it.
  ///   - time: When, in seconds.
  mutating func step(_ magnification: CGFloat, at time: TimeInterval) {
    spread *= max(1 + magnification, .leastNonzeroMagnitude)
    let mark = Mark(time: time, level: log(spread))
    guard let last = marks.last, time - last.time < Self.rest else {
      marks = [mark]
      speed = .zero
      return
    }
    if time <= last.time {
      marks[marks.count - 1].level = mark.level
    } else {
      marks.append(mark)
    }
    let start = time - Self.stretch
    while marks.count > 2, marks[1].time <= start {
      marks.removeFirst()
    }
    speed = Self.speed(over: marks, since: start)
  }

  /// How fast it goes as the fingers lift at `time`: none where they rested before lifting.
  ///
  /// - Parameter time: When they lifted, in seconds.
  /// - Returns: The speed, in log zoom a second.
  func speed(liftedAt time: TimeInterval) -> CGFloat {
    guard let last = marks.last, time - last.time < Self.rest else {
      return .zero
    }
    return speed
  }

  // The speed from `start` to the last step, the spread taken to grow evenly between two steps; from the first step
  // where they don't reach back that far.
  private static func speed(over marks: [Mark], since start: TimeInterval) -> CGFloat {
    guard let first = marks.first, let last = marks.last, last.time > first.time else {
      return .zero
    }
    guard first.time < start, marks.count > 1 else {
      return (last.level - first.level) / CGFloat(last.time - first.time)
    }
    let next = marks[1]
    let share = CGFloat((start - first.time) / (next.time - first.time))
    let level = first.level + (next.level - first.level) * share
    return (last.level - level) / CGFloat(last.time - start)
  }
}
