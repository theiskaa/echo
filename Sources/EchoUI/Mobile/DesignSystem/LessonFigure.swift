import SwiftUI

/// The trackpad lesson's pictures: for each gesture, where its fingers are at each moment of a loop, as soft
/// fingertips on the pad, and the short trail each leaves behind it as it moves, as a real finger's on the pad does.
/// The still picture Reduce Motion shows is the loop held at the moment that says the gesture best, its trail showing
/// which way it goes. Pure.
enum LessonFigure {
  /// How long one loop of a gesture takes, in seconds.
  static let loop = 2.6
  /// How many times a gesture nobody does plays before it stands still: on an untouched visit with a still picture, an
  /// iPhone Air's simulator, drawing 60 times a second, spent 18% of a core while it played and 0.35% once it stood.
  /// How many times is unmeasured.
  static let plays = 8.0
  /// How far before the moment it stands at a gesture begins to slow, of a loop, so it never halts in full flight.
  /// Unmeasured.
  static let slowing = 0.15
  /// A finger's size.
  static let finger: CGFloat = 40
  /// How much smaller a finger draws at its deepest press, of its size.
  static let pressed: CGFloat = 0.84
  /// How far a tap's ring spreads, of a finger's size.
  static let ripple: CGFloat = 2.2
  /// The width of a finger's edge and its ring's.
  static let line: CGFloat = 1.5
  /// How strong a finger's face is, resting, pressed and dragging; its edge; and its trail.
  static let face = 0.16
  static let facePressed = 0.32
  static let faceDragging = 0.42
  static let edge = 0.55
  static let trail = 0.12
  // The two fingers' places across, of the figure's width.
  private static let pair = (0.4, 0.6)

  /// Where in its loop a gesture is: it plays a while, then slows to a stand at the moment that says it best
  /// (``still(_:)``).
  ///
  /// - Parameters:
  ///   - gesture: The gesture.
  ///   - time: How long it has been in sight, in seconds.
  /// - Returns: 0 at the loop's start, up to 1 at its end.
  static func phase(_ gesture: PadGesture, after time: TimeInterval) -> Double {
    let loops = max(.zero, time) / loop
    let slowed = loops - (plays + still(gesture) - slowing)
    guard slowed > 0 else {
      return loops.truncatingRemainder(dividingBy: 1)
    }
    // Slowing evenly, it takes twice as long for its last way as at full speed.
    let left = max(0, 1 - slowed / (2 * slowing))
    return still(gesture) - slowing * left * left
  }

  /// Whether a gesture has played its times and stands still.
  ///
  /// - Parameters:
  ///   - gesture: The gesture.
  ///   - time: How long it has been in sight, in seconds.
  /// - Returns: Whether it has.
  static func hasPlayed(_ gesture: PadGesture, after time: TimeInterval) -> Bool {
    time >= (plays + still(gesture) + slowing) * loop
  }

  /// The moment of the loop that says the gesture best, held while Reduce Motion is on, and once it has played.
  ///
  /// - Parameter gesture: The gesture.
  /// - Returns: Its phase.
  static func still(_ gesture: PadGesture) -> Double {
    switch gesture {
    case .move, .scroll: 0.45
    case .click, .rightClick, .drop: 0.48
    case .drag, .regrip: 0.7
    }
  }

  /// The gesture's fingers at a moment of its loop.
  ///
  /// - Parameters:
  ///   - gesture: The gesture.
  ///   - phase: Where in its loop, 0 to 1.
  ///   - size: The figure's size, in points.
  /// - Returns: Its fingers.
  static func fingers(_ gesture: PadGesture, at phase: Double, in size: CGSize) -> [LessonFinger] {
    let shown = fade(phase)
    switch gesture {
    case .move:
      let start = CGPoint(x: 0.22, y: 0.64)
      let end = CGPoint(x: 0.78, y: 0.36)
      let at = between(start, end, ease(phase, from: 0.15, to: 0.7))
      return [LessonFinger(at: point(at, in: size), shown: shown)]
    case .click, .rightClick:
      let places = gesture == .click ? [0.5] : [pair.0, pair.1]
      return places.map {
        LessonFinger(
          at: point(CGPoint(x: $0, y: 0.5), in: size),
          shown: shown,
          press: bump(phase, from: 0.32, to: 0.52),
          ripple: span(phase, from: 0.42, to: 0.8)
        )
      }
    case .scroll:
      let y = 0.7 - 0.4 * ease(phase, from: 0.15, to: 0.7)
      return [pair.0, pair.1].map { LessonFinger(at: point(CGPoint(x: $0, y: y), in: size), shown: shown) }
    case .drag:
      // A tap, the finger back at once, a short rest as its ring fills, then the move that drags.
      let start = CGPoint(x: 0.24, y: 0.62)
      let end = CGPoint(x: 0.76, y: 0.38)
      let at = between(start, end, ease(phase, from: 0.52, to: 0.85))
      let hold = phase < 0.36 ? nil : min(max((phase - 0.36) / 0.14, 0), 1)
      return [
        LessonFinger(
          at: point(at, in: size),
          shown: shown * (1 - bump(phase, from: 0.24, to: 0.34)),
          press: bump(phase, from: 0.1, to: 0.22),
          ripple: span(phase, from: 0.16, to: 0.34),
          hold: hold,
          drags: phase >= 0.5
        )
      ]
    case .regrip:
      // Dragging, the finger lifts and comes back where it began, and drags on the same way.
      let start = CGPoint(x: 0.24, y: 0.62)
      let end = CGPoint(x: 0.6, y: 0.45)
      let first = ease(phase, from: 0.08, to: 0.38)
      let second = ease(phase, from: 0.56, to: 0.86)
      let at = phase < 0.47 ? between(start, end, first) : between(start, end, second)
      let lift = bump(phase, from: 0.38, to: 0.56)
      return [LessonFinger(at: point(at, in: size), shown: shown * (1 - lift), drags: true)]
    case .drop:
      // Dragging, the finger lifts, then taps once to drop.
      let at = point(CGPoint(x: 0.5, y: 0.5), in: size)
      return [
        LessonFinger(
          at: at,
          shown: shown * (1 - bump(phase, from: 0.2, to: 0.34)),
          press: bump(phase, from: 0.36, to: 0.56),
          ripple: span(phase, from: 0.46, to: 0.84),
          drags: phase < 0.27
        )
      ]
    }
  }

  /// The short trail each finger leaves as it moves: from where it set off, or no farther back than a real finger's
  /// trail reaches, to where it is; none for a tap, and none before it moves.
  ///
  /// - Parameters:
  ///   - gesture: The gesture.
  ///   - fingers: Its fingers now, in the order ``fingers(_:at:in:)`` gives them.
  ///   - size: The figure's size, in points.
  /// - Returns: Each trail, from its far end to the finger, in the figure's points.
  static func trails(_ gesture: PadGesture, of fingers: [LessonFinger], in size: CGSize) -> [(CGPoint, CGPoint)] {
    let starts: [CGPoint] =
      switch gesture {
      case .move: [CGPoint(x: 0.22, y: 0.64)]
      case .drag, .regrip: [CGPoint(x: 0.24, y: 0.62)]
      case .scroll: [CGPoint(x: pair.0, y: 0.7), CGPoint(x: pair.1, y: 0.7)]
      case .click, .rightClick, .drop: []
      }
    return zip(starts, fingers)
      .compactMap { start, finger in
        let from = point(start, in: size)
        let length = hypot(finger.at.x - from.x, finger.at.y - from.y)
        guard length > 0 else {
          return nil
        }
        let share = min(1, TouchLayout.trailLength / length)
        let tail = CGPoint(
          x: finger.at.x - (finger.at.x - from.x) * share,
          y: finger.at.y - (finger.at.y - from.y) * share
        )
        return (tail, finger.at)
      }
  }

  /// How strong a finger's face is: resting, deeper as it presses, and strongest while it drags.
  ///
  /// - Parameter finger: The finger.
  /// - Returns: Its face's opacity.
  static func strength(of finger: LessonFinger) -> Double {
    guard !finger.drags else {
      return faceDragging
    }
    return face + (facePressed - face) * finger.press
  }

  /// The ring that fills round a finger as it holds, from its top, clockwise.
  ///
  /// - Parameters:
  ///   - middle: The finger's middle.
  ///   - across: The finger's size as drawn.
  ///   - done: How much of the hold has passed, 0 to 1.
  /// - Returns: The ring so far.
  static func holdRing(round middle: CGPoint, across: CGFloat, done: Double) -> Path {
    Path { path in
      guard done > 0 else {
        return
      }
      path.addArc(
        center: middle,
        radius: across / 2 + line * 2,
        startAngle: .degrees(-90),
        endAngle: .degrees(-90 + 360 * done),
        clockwise: false
      )
    }
  }

  // A point given as shares of the figure's size, in its points.
  private static func point(_ share: CGPoint, in size: CGSize) -> CGPoint {
    CGPoint(x: share.x * size.width, y: share.y * size.height)
  }

  // A point a share of the way from one to another.
  private static func between(_ start: CGPoint, _ end: CGPoint, _ share: Double) -> CGPoint {
    CGPoint(x: start.x + (end.x - start.x) * share, y: start.y + (end.y - start.y) * share)
  }

  // How far between two moments of the loop it is, eased in and out: 0 before, 1 after.
  private static func ease(_ phase: Double, from start: Double, to end: Double) -> Double {
    let share = min(max((phase - start) / (end - start), 0), 1)
    return share * share * (3 - 2 * share)
  }

  // How far a press is at a moment: up to its deepest halfway between two moments, and back.
  private static func bump(_ phase: Double, from start: Double, to end: Double) -> Double {
    let share = min(max((phase - start) / (end - start), 0), 1)
    return sin(share * .pi)
  }

  // How far a tap's ring has spread between two moments; nil outside them.
  private static func span(_ phase: Double, from start: Double, to end: Double) -> Double? {
    guard phase >= start, phase <= end else {
      return nil
    }
    return (phase - start) / (end - start)
  }

  // How much of the fingers shows: landing at the loop's start, lifting before its end.
  private static func fade(_ phase: Double) -> Double {
    min(min(phase / 0.08, 1), min(max((0.96 - phase) / 0.08, 0), 1))
  }
}
