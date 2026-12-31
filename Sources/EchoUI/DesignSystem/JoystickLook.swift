import SwiftUI

/// How the keys row draws its arrows' joystick, on its key at rest (``ArrowsGlyph``) and on the dial that stands above
/// the thumb while one holds the key (``ArrowJoystick``), as shares of the width it is drawn at, so it draws alike at
/// every text size. Each arrowhead is a solid triangle pointing out, its corners round: a small triangle whose line is
/// thick enough to fill it. The dot sits at the middle; on the dial it is the knob, which follows the finger.
struct JoystickLook: Equatable {
  /// From the edge in to the tip of an arrowhead's triangle, whose line goes half its thickness farther out.
  let headTip: CGFloat
  /// The triangle's base, across its arrow's way.
  let headWidth: CGFloat
  /// The triangle's depth, from its base out to its tip.
  let headDepth: CGFloat
  /// How thick the triangle's line is: enough to fill it, and half of it is how round its corners are.
  let headLine: CGFloat
  /// The dot's width.
  let dot: CGFloat
  /// How far the dot leans toward the arrow going.
  var lean = CGFloat.zero
  /// The farthest the dot goes from the middle following a finger, as a knob does: short of the arrowheads.
  var travel = CGFloat.zero

  /// On the key, in the 28 pt box every symbol of the row stands in at the default text size: small arrowheads between
  /// the ring and a dot 8 pt across.
  static let key = JoystickLook(headTip: 0.185, headWidth: 0.097, headDepth: 0.054, headLine: 0.046, dot: 0.29)

  /// On the dial, 64 pt across at the default text size: arrowheads 9 by 7 pt, and a knob 20 pt across that stops just
  /// short of them.
  static let dial = JoystickLook(
    headTip: 0.12,
    headWidth: 0.09,
    headDepth: 0.06,
    headLine: 0.05,
    dot: 0.31,
    lean: 0.09,
    travel: 0.1
  )

  /// The ring round the key's arrowheads: from the box's edge in to it, and its line, 1.7 pt at the default text size,
  /// as thick as the lines of the symbols beside it.
  static let ringInset: CGFloat = 0.054
  static let ringLine: CGFloat = 0.06
  /// The side of the dial lit for the arrow going, as shares of the dial's width: from the middle out to where it
  /// starts, under the knob, and to where it ends, a hair inside the rim; the rounding of its corners; how far round
  /// from its arrow's way it reaches either side, up to its neighbours; and how strong the accent is where it starts,
  /// on its way to full at the rim.
  static let sideFrom: CGFloat = 0.13
  static let sideTo: CGFloat = 0.47
  static let sideCorner: CGFloat = 0.03
  static let quarter = Angle.degrees(45)
  static let sideInk = 0.35

  /// Each arrow with the way it points from the middle, round from the right as the system's angles go.
  static let ways: [(arrow: KeyRowKey, toward: Angle)] = [
    (.right, .zero), (.down, .radians(.pi / 2)), (.left, .radians(.pi)), (.up, .radians(-.pi / 2)),
  ]

  /// The key's dot is drawn as a ring this share of its width across, whose line is thick enough to fill it: glass
  /// draws a filled shape faint, seen on iOS 27.2, and a line in the key's whole ink.
  static let dotCore: CGFloat = 0.25
  /// An arrowhead's ink on the dial while its arrow isn't going, of the label colour's: quieter than the key's, so the
  /// lit one leads.
  static let headInk = 0.4
  /// An arrowhead's ink on the dial under Increase Contrast: the label colour at full strength.
  static let contrastHeadInk = 1.0
  /// The hairline round the knob at rest, which sets the white knob off a light dial: its width in points, its ink.
  static let knobEdge: CGFloat = 0.5
  static let knobEdgeInk = 0.15
  /// The knob's shadow: its strength, its blur and how far down it falls, in points.
  static let knobShadowInk = 0.22
  static let knobShadow: CGFloat = 3
  static let knobShadowDrop: CGFloat = 1

  /// One arrowhead's triangle, pointing out toward its arrow, its tip ``headTip`` in from the edge.
  ///
  /// - Parameters:
  ///   - toward: The way its arrow points from the middle, round from the right as the system's angles go.
  ///   - rect: The frame it is drawn in.
  /// - Returns: The middle of the line that fills it (``line(side:)``).
  func head(toward: Angle, in rect: CGRect) -> Path {
    let side = min(rect.width, rect.height)
    let tip = side / 2 - headTip * side
    let base = tip - headDepth * side
    let half = headWidth * side / 2
    let way = CGVector(dx: cos(toward.radians), dy: sin(toward.radians))
    let middle = CGPoint(x: rect.midX, y: rect.midY)
    func point(out: CGFloat, across: CGFloat) -> CGPoint {
      CGPoint(x: middle.x + way.dx * out - way.dy * across, y: middle.y + way.dy * out + way.dx * across)
    }
    var path = Path()
    path.move(to: point(out: tip, across: .zero))
    path.addLine(to: point(out: base, across: half))
    path.addLine(to: point(out: base, across: -half))
    path.closeSubpath()
    return path
  }

  /// The line that fills an arrowhead and rounds its corners, `side` across.
  ///
  /// - Parameter side: The width it is drawn at.
  /// - Returns: The line.
  func line(side: CGFloat) -> StrokeStyle {
    StrokeStyle(lineWidth: headLine * side, lineCap: .round, lineJoin: .round)
  }

  /// Where the joystick's knob stands for a finger `translation` from where it landed: the way the finger went, as far
  /// as it went of ``KeyRowLayout/stickReach``, and at the edge from there on, so the knob follows the finger without a
  /// jump and stops at the rim.
  ///
  /// - Parameter translation: How far the finger is from where it landed, across and down.
  /// - Returns: The knob's lean, its length from none at the middle to one at the edge.
  static func knob(_ translation: CGSize) -> CGSize {
    let distance = hypot(translation.width, translation.height)
    guard distance > .zero else {
      return .zero
    }
    let share = min(distance, KeyRowLayout.stickReach) / distance / KeyRowLayout.stickReach
    return CGSize(width: translation.width * share, height: translation.height * share)
  }

  /// Where the dot stands from the well's middle while a finger holds the knob (``knob(_:)``): as far along its
  /// ``travel`` as the knob leans; at the middle under Reduce Motion, where the lit side says which arrow goes.
  ///
  /// - Parameters:
  ///   - knob: The knob's lean.
  ///   - side: The well's width.
  ///   - moves: Whether things may slide, false under Reduce Motion.
  /// - Returns: How far the dot is moved.
  func following(_ knob: CGSize, side: CGFloat, moves: Bool = true) -> CGSize {
    guard moves else {
      return .zero
    }
    return CGSize(width: knob.width * travel * side, height: knob.height * travel * side)
  }

  /// Where the dot stands from the well's middle: leaning toward the arrow going, or at the middle while none is, and
  /// always under Reduce Motion, where the lit side says which arrow goes.
  ///
  /// - Parameters:
  ///   - toward: The way the arrow going points; nil while none is.
  ///   - side: The well's width.
  ///   - moves: Whether things may slide, false under Reduce Motion.
  /// - Returns: How far the dot is moved.
  func leaning(toward: Angle?, side: CGFloat, moves: Bool = true) -> CGSize {
    guard let toward, moves else {
      return .zero
    }
    return CGSize(width: cos(toward.radians) * lean * side, height: sin(toward.radians) * lean * side)
  }
}
