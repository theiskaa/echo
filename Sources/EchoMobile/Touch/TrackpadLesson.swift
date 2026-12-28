import CoreGraphics
import EchoUI

/// The trackpad's lesson, a step for each of its gestures in their order (``PadGesture``), each passed only by doing
/// it on the pad: a finger sliding far enough, a tap of one finger, two fingers scrolling far enough, a tap of two,
/// then a whole drag: a tap, a pause and a move far enough, a lift and a finger back carrying it on far enough, and a
/// drop the person makes. A drag dropped by hand before a finger carried it on ends the lesson too, as it was a
/// whole drag; one that ends any other way goes back to its start. What is done before a step has stood long enough to
/// be seen doesn't count, so a gesture already under way as the lesson begins, or as a step comes, never passes a step
/// the person didn't see; a drag's regrip and drop follow the drag the lesson saw, and count at once. Pure.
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
    /// The primary button alone, pressed by a single hold.
    case press
    /// The primary button alone, pressed by a tap, a pause and a move, in the stroke that began the drag.
    case drag
    /// The primary button alone, a drag carried on by a finger that came back to it.
    case regrip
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
  /// How far a drag goes in the stroke that began it before its step passes, in points on the glass. Unmeasured.
  static let dragTravel: CGFloat = 60
  /// How far a finger back on a drag carries it before the regrip's step passes, in points on the glass. Unmeasured.
  static let regripTravel: CGFloat = 40

  /// The step under way; nil once the lesson is done.
  private(set) var step: PadGesture?
  /// Whether the person asked for it, with Play the Trackpad Lesson; else it began by itself.
  let asked: Bool
  // When the step under way came, and how far its gesture has gone since it could be seen.
  private var since: Duration
  private var travel: CGFloat = 0

  /// Starts the lesson at its first step.
  ///
  /// - Parameters:
  ///   - time: When it starts.
  ///   - asked: Whether the person asked for it.
  init(at time: Duration, asked: Bool = false) {
    self.asked = asked
    step = PadGesture.allCases.first
    since = time
  }

  /// Whether the lesson is done.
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
    case .drag where holding == .drag:
      return went(distance, needed: Self.dragTravel, at: time)
    case .regrip where holding == .regrip:
      return went(distance, needed: Self.regripTravel, at: time, waits: false)
    default:
      return false
    }
  }

  /// A drag's button came up.
  ///
  /// - Parameters:
  ///   - byHand: Whether the person made the drop: a lift, a tap, or a grace run out; not a cancel or a let go.
  ///   - time: When.
  /// - Returns: Whether that ended the lesson; a drag that ends any other way after its start goes back to it,
  ///   and one that ends before counts nothing towards the next.
  mutating func dropped(byHand: Bool, at time: Duration) -> Bool {
    switch step {
    case .regrip where byHand, .drop where byHand:
      step = nil
      return true
    case .regrip, .drop:
      step = .drag
      since = time
      travel = .zero
      return false
    case .drag:
      travel = .zero
      return false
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

  // The step's gesture went `distance` farther: it passes once it has gone as far as needed since it could be seen, or
  // in all where it needn't wait to be.
  private mutating func went(_ distance: CGFloat, needed: CGFloat, at time: Duration, waits: Bool = true) -> Bool {
    guard !waits || seen(at: time) else {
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

  // The next step comes.
  private mutating func pass(at time: Duration) {
    step = step.flatMap { PadGesture(rawValue: $0.rawValue + 1) }
    since = time
    travel = .zero
  }
}
