import SwiftUI

/// The trackpad lesson's pictures: for each gesture, where its fingers are at each moment of a loop, and the tracks
/// they follow, with an arrow at their end. The still picture Reduce Motion shows is the loop held at the moment that
/// says the gesture best, with its tracks. Pure.
enum LessonFigure {
  /// How long one loop of a gesture takes, in seconds.
  static let loop = 2.6
  /// A finger's size.
  static let finger: CGFloat = 40
  /// How much smaller a finger draws at its deepest press, of its size.
  static let pressed: CGFloat = 0.84
  /// How far a tap's ring spreads, of a finger's size.
  static let ripple: CGFloat = 2.2
  /// The width of a finger's edge, its ring's and its track's.
  static let line: CGFloat = 1.5
  /// The dashes of a track.
  static let dash: [CGFloat] = [5, 5]
  /// How long a track's arrowhead is.
  static let arrow: CGFloat = 9
  /// How wide a track's arrowhead opens, either side of the track, in radians.
  static let arrowOpen = Double.pi / 5
  /// How strong a finger's face is, resting, pressed and dragging, and its track.
  static let face = 0.22
  static let facePressed = 0.4
  static let faceDragging = 0.5
  static let track = 0.35
  // The two fingers' places across, of the figure's width.
  private static let pair = (0.4, 0.6)

  /// Where in its loop a gesture is at a moment.
  ///
  /// - Parameter date: The moment.
  /// - Returns: 0 at the loop's start, up to 1 at its end.
  static func phase(of date: Date) -> Double {
    date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: loop) / loop
  }

  /// The moment of the loop that says the gesture best, held while Reduce Motion is on.
  ///
  /// - Parameter gesture: The gesture.
  /// - Returns: Its phase.
  static func still(_ gesture: PadGesture) -> Double {
    switch gesture {
    case .move, .scroll: 0.45
    case .click, .rightClick: 0.48
    case .drag: 0.6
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
      let start = CGPoint(x: 0.24, y: 0.62)
      let end = CGPoint(x: 0.76, y: 0.38)
      let at = between(start, end, ease(phase, from: 0.42, to: 0.8))
      let hold = min(max((phase - 0.1) / 0.3, 0), 1)
      return [LessonFinger(at: point(at, in: size), shown: shown, hold: hold, drags: phase >= 0.4)]
    }
  }

  /// The tracks the gesture's fingers follow, each a line ending in an arrowhead; none for a tap.
  ///
  /// - Parameters:
  ///   - gesture: The gesture.
  ///   - size: The figure's size, in points.
  /// - Returns: Each track's lines, in the figure's points.
  static func tracks(_ gesture: PadGesture, in size: CGSize) -> [[CGPoint]] {
    switch gesture {
    case .move:
      [track(from: CGPoint(x: 0.22, y: 0.64), to: CGPoint(x: 0.78, y: 0.36), in: size)]
    case .drag:
      [track(from: CGPoint(x: 0.24, y: 0.62), to: CGPoint(x: 0.76, y: 0.38), in: size)]
    case .scroll:
      [pair.0, pair.1].map { track(from: CGPoint(x: $0, y: 0.7), to: CGPoint(x: $0, y: 0.3), in: size) }
    case .click, .rightClick:
      []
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

  // A track from a point to a point, in the figure's share of its size, with its arrowhead: the line, then the head's
  // two strokes back from its end.
  private static func track(from start: CGPoint, to end: CGPoint, in size: CGSize) -> [CGPoint] {
    let from = point(start, in: size)
    let to = point(end, in: size)
    let angle = atan2(Double(to.y - from.y), Double(to.x - from.x))
    let head = { (side: Double) -> CGPoint in
      let turned = angle + .pi + side * arrowOpen
      return CGPoint(x: to.x + arrow * cos(turned), y: to.y + arrow * sin(turned))
    }
    return [from, to, head(1), to, head(-1)]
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
