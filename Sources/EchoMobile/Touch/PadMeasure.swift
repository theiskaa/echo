import CoreGraphics
import EchoLink
import EchoWire

/// What the trackpad's strokes and coasts did, for the log of a debug build, so trials on a device can be read
/// afterwards (`link-measure.sh`): for each stroke, how many fingers it had, what its first finger landed on, how long
/// after a tap's lift it landed, when the drawn pointer first moved, what was decided of it and when, how far it went,
/// the widest its finger wobbled at a rest, and when it lifted, and the gaps between the pointer's moves sent
/// meanwhile; for each coast, its steps and the gaps between them, and what ended it; for each of the Mac's pointer
/// shapes as it arrives, how long after the last move sent. Times are counted from the stroke's landing, on the
/// touches' clock; no key, text or place is kept. Pure.
nonisolated struct PadMeasure {
  /// What was decided of a stroke.
  enum Decision: String {
    /// A click at the pointer.
    case tap
    /// The pointer moves.
    case move
    /// A held finger pressed the button.
    case press
    /// A touch after a tap rests, ready to drag.
    case prepare
    /// The ready touch moved: the button went down and drags.
    case commit
    /// A touch that came back to a drag carries it on.
    case regrip
    /// A tap let a drag's button up.
    case drop
    /// Two fingers were read as a scroll of the Mac.
    case scroll
    /// Two fingers were read as a pinch of the picture.
    case pinch
    /// It lifted with nothing sent.
    case nothing
  }

  /// Why a coast ended.
  enum CoastEnd: String {
    /// A finger landed.
    case brake
    /// It slowed to nothing.
    case stop
    /// It was let go, or the display changed.
    case cut
  }

  private static let millisecond = Duration.milliseconds(1)
  private static let tenthsInPoint: CGFloat = 10

  // The stroke under way, from its first finger's landing.
  private var landed: Duration?
  private var fingers = 0
  private var stroke = ""
  private var afterTap: Duration?
  private var firstMotion: Duration?
  private var decisions: [(Decision, Duration)] = []
  private var travel: CGFloat = 0
  private var wobble: CGFloat = 0
  // How far apart two fingers were as they began, which how much they must spread for a pinch is a share of.
  private var apart: CGFloat?
  private var moves = Spread(.time)
  private var lastMove: Duration?
  // When the pointer's last move went to the Mac, of any stroke.
  private var lastSent: Duration?
  // When the last stroke that tapped lifted.
  private var tapLifted: Duration?
  // The coast under way, from its first step.
  private var coastBegan: Duration?
  private var coastSteps = 0
  private var coastGaps = Spread(.time)
  private var lastStep: Duration?

  /// A finger landed: the first begins a stroke, which says what it landed on.
  ///
  /// - Parameters:
  ///   - stroke: What the stroke does, as its first finger decided it.
  ///   - time: When, on the touches' clock.
  mutating func landed(_ stroke: FingerStroke, at time: Duration) {
    guard landed == nil else {
      fingers += 1
      return
    }
    landed = time
    fingers = 1
    self.stroke = Self.name(of: stroke)
    afterTap = tapLifted.map { time - $0 }
    firstMotion = nil
    decisions = []
    travel = .zero
    wobble = .zero
    apart = nil
    moves = Spread(.time)
    lastMove = nil
  }

  /// The drawn pointer moved, here or on the Mac.
  ///
  /// - Parameters:
  ///   - distance: How far the finger went for it, in points on the glass.
  ///   - time: When, on the touches' clock.
  mutating func moved(by distance: CGFloat, at time: Duration) {
    guard landed != nil else {
      return
    }
    firstMotion = firstMotion ?? time
    travel += distance
  }

  /// The pointer's move went to the Mac.
  ///
  /// - Parameter time: When, on the touches' clock.
  mutating func sent(at time: Duration) {
    if let lastMove {
      moves.add(Self.nanoseconds(time - lastMove))
    }
    lastMove = time
    lastSent = time
  }

  /// The stroke's finger rested, wobbling this far at most.
  ///
  /// - Parameter distance: The widest wobble, in points on the glass.
  mutating func rested(wobbling distance: CGFloat) {
    guard landed != nil else {
      return
    }
    wobble = max(wobble, distance)
  }

  /// Two fingers alone are down, this far apart as they begin; only the first distance of a stroke is kept.
  ///
  /// - Parameter distance: How far apart, in points on the glass.
  mutating func paired(apart distance: CGFloat) {
    guard landed != nil, apart == nil else {
      return
    }
    apart = distance
  }

  /// The Mac's pointer took a shape: its line, which says how long after the last move sent it arrived.
  ///
  /// - Parameters:
  ///   - shape: The shape.
  ///   - time: When it arrived, on the touches' clock.
  /// - Returns: The line.
  func shaped(_ shape: PointerShape, at time: Duration) -> String {
    [
      "run=trackpad side=shape",
      "shape=\(shape)",
      "afterMove=\(lastSent.map { Self.milliseconds(time - $0) } ?? "-")",
    ]
    .joined(separator: " ")
  }

  /// Two fingers' scroll began: its line, which says how far its first step went, in the stage's points.
  ///
  /// - Parameter distance: How far.
  /// - Returns: The line.
  func scrolled(first distance: CGFloat) -> String {
    "run=trackpad side=scroll first=\(Self.tenths(distance))"
  }

  /// Something was decided of the stroke.
  ///
  /// - Parameters:
  ///   - decision: What.
  ///   - time: When, on the touches' clock.
  mutating func decided(_ decision: Decision, at time: Duration) {
    guard landed != nil else {
      return
    }
    decisions.append((decision, time))
  }

  /// Every finger lifted: the stroke's line.
  ///
  /// - Parameter time: When, on the touches' clock.
  /// - Returns: The line; nil with no stroke under way.
  mutating func lifted(at time: Duration) -> String? {
    guard let landed else {
      return nil
    }
    self.landed = nil
    let decided = decisions.isEmpty ? [(Decision.nothing, time)] : decisions
    tapLifted = decided.last?.0 == .tap ? time : nil
    let said = decided.map { "\($0.0.rawValue)@\(Self.milliseconds($0.1 - landed))" }
      .joined(separator: ",")
    return [
      "run=trackpad side=pad",
      "stroke=\(stroke)",
      "fingers=\(fingers)",
      "landed=\(Self.milliseconds(landed))",
      "afterTap=\(afterTap.map(Self.milliseconds) ?? "-")",
      "first=\(firstMotion.map { Self.milliseconds($0 - landed) } ?? "-")",
      "decided=\(said)",
      "travel=\(Int(travel.rounded()))",
      "wobble=\(Self.tenths(wobble))",
      "apart=\(apart.map(Self.tenths) ?? "-")",
      "lifted=\(Self.milliseconds(time - landed))",
      "moves=\(moves.line)",
    ]
    .joined(separator: " ")
  }

  /// A coast stepped.
  ///
  /// - Parameter time: When, on the refreshes' clock.
  mutating func coasted(at time: Duration) {
    coastBegan = coastBegan ?? time
    coastSteps += 1
    if let lastStep {
      coastGaps.add(Self.nanoseconds(time - lastStep))
    }
    lastStep = time
  }

  /// The coast ended.
  ///
  /// - Parameters:
  ///   - end: Why.
  ///   - time: When, on the refreshes' clock; a cut, told on another clock, counts as ending at the last step.
  /// - Returns: Its line; nil with none under way.
  mutating func coastEnded(_ end: CoastEnd, at time: Duration) -> String? {
    guard let began = coastBegan else {
      return nil
    }
    let time = end == .cut ? lastStep ?? time : time
    defer {
      coastBegan = nil
      coastSteps = 0
      coastGaps = Spread(.time)
      lastStep = nil
    }
    return [
      "run=trackpad side=coast",
      "steps=\(coastSteps)",
      "span=\(Self.milliseconds(time - began))",
      "ended=\(end.rawValue)",
      "gaps=\(coastGaps.line)",
    ]
    .joined(separator: " ")
  }

  private static func name(of stroke: FingerStroke) -> String {
    switch stroke {
    case .pointer(let button): button == Click.primary ? "pad" : "corner"
    case .scroll: "touch"
    case .place: "place"
    case .switcher: "switcher"
    }
  }

  private static func milliseconds(_ duration: Duration) -> String {
    let whole = duration / millisecond
    return String(Int(whole.rounded()))
  }

  // A distance to a tenth of a point.
  private static func tenths(_ distance: CGFloat) -> String {
    let scaled = distance * tenthsInPoint
    return String(Double(scaled.rounded() / tenthsInPoint))
  }

  private static func nanoseconds(_ duration: Duration) -> UInt64 {
    UInt64(max(.zero, duration / .nanoseconds(1)))
  }
}
