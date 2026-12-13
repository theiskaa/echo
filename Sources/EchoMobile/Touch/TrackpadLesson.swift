import CoreGraphics
import EchoUI

/// The trackpad's lesson, a step for each of its gestures in their order (``PadGesture``), each passed only by doing
/// it on the pad: a finger sliding far enough, a tap of one finger, two fingers scrolling far enough, a tap of two, and
/// a held finger dragging far enough with the primary button alone. What is done before a step has stood long enough
/// to be seen doesn't count, so a gesture already under way as the lesson begins, or as a step comes, never passes a
/// step the person didn't see. Pure.
nonisolated struct TrackpadLesson: Equatable {
  /// What tapped.
  enum Tap: Equatable {
    /// One finger, a click.
    case one
    /// Two fingers, a right click.
    case two
    /// One finger in the pad's corner, a right click, as on a Mac's trackpad.
    case corner
  }

  /// What the finger moving the pointer holds down.
  enum Holding: Equatable {
    /// No button: it only moves the pointer.
    case nothing
    /// The primary button alone, as a held finger drags.
    case primary
    /// Another button, as two fingers' hold drags.
    case other
  }

  /// How long a step stands before what is done on the pad counts: about the time to see its picture and read its line.
  /// Unmeasured.
  static let seen = Duration.milliseconds(800)
  /// How far one finger slides before the first step passes, in points on the glass: about a third of an upright
  /// phone's pad, so a finger only landing never passes it. Unmeasured.
  static let moveTravel: CGFloat = 120
  /// How far two fingers scroll before the scrolling step passes, in points on the glass. Unmeasured.
  static let scrollTravel: CGFloat = 60
  /// How far a held finger drags before the last step passes, in points on the glass. Unmeasured.
  static let dragTravel: CGFloat = 60

  /// The step under way; nil once the last is passed.
  private(set) var step: PadGesture?
  // When the step under way came, and how far its gesture has gone since it could be seen.
  private var since: Duration
  private var travel: CGFloat = 0

  /// Starts the lesson at its first step.
  ///
  /// - Parameter time: When it starts.
  init(at time: Duration) {
    step = PadGesture.allCases.first
    since = time
  }

  /// Whether every step is passed.
  var isDone: Bool {
    step == nil
  }

  /// The lesson came into sight again: its step stands long enough to be seen before what is done counts, from the
  /// start.
  ///
  /// - Parameter time: When.
  mutating func shown(at time: Duration) {
    since = time
    travel = .zero
  }

  /// One finger moved the pointer, a button up or held.
  ///
  /// - Parameters:
  ///   - distance: How far it moved, in points on the glass.
  ///   - holding: What it holds down.
  ///   - time: When.
  /// - Returns: Whether that passed the step.
  mutating func moved(by distance: CGFloat, holding: Holding, at time: Duration) -> Bool {
    switch step {
    case .move where holding == .nothing:
      return went(distance, needed: Self.moveTravel, at: time)
    case .drag where holding == .primary:
      return went(distance, needed: Self.dragTravel, at: time)
    default:
      return false
    }
  }

  /// Fingers tapped: one finger's tap passes the click's step, and two fingers' or the corner's the right click's.
  ///
  /// - Parameters:
  ///   - tap: What tapped.
  ///   - time: When.
  /// - Returns: Whether that passed the step.
  mutating func tapped(_ tap: Tap, at time: Duration) -> Bool {
    let wanted: PadGesture = tap == .one ? .click : .rightClick
    guard step == wanted, seen(at: time) else {
      return false
    }
    pass(at: time)
    return true
  }

  /// Two fingers scrolled.
  ///
  /// - Parameters:
  ///   - distance: How far, in points on the glass.
  ///   - time: When.
  /// - Returns: Whether that passed the step.
  mutating func scrolled(by distance: CGFloat, at time: Duration) -> Bool {
    step == .scroll && went(distance, needed: Self.scrollTravel, at: time)
  }

  // The step's gesture went `distance` farther: it passes once it has gone as far as needed since it could be seen.
  private mutating func went(_ distance: CGFloat, needed: CGFloat, at time: Duration) -> Bool {
    guard seen(at: time) else {
      return false
    }
    travel += distance
    guard travel >= needed else {
      return false
    }
    pass(at: time)
    return true
  }

  // Whether the step under way has stood long enough to be seen.
  private func seen(at time: Duration) -> Bool {
    time - since >= Self.seen
  }

  // The next step comes, or the lesson is done.
  private mutating func pass(at time: Duration) {
    step = step.flatMap { PadGesture(rawValue: $0.rawValue + 1) }
    since = time
    travel = .zero
  }
}
