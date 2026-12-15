import SwiftUI

/// How the keys row draws its arrows' joystick on the dial that stands above the thumb while one holds the key
/// (``ArrowJoystick``), as shares of the dial's round well's width, so it draws alike at every text size. Each
/// arrowhead is a solid triangle pointing out, its tip short of the well's edge; the dot sits at the middle and leans
/// toward the arrow going; an arc on the edge beside that arrow, between its tip and the edge, marks it.
struct JoystickLook: Equatable {
  /// From the well's edge in to an arrowhead's tip.
  let headTip: CGFloat
  /// An arrowhead's base, across its arrow's way.
  let headWidth: CGFloat
  /// An arrowhead's depth, from its base out to its tip.
  let headDepth: CGFloat
  /// An arrowhead's ink while its arrow isn't going, of the label colour's.
  let headInk: Double
  /// The dot's width.
  let dot: CGFloat
  /// How far the dot leans toward the arrow going.
  let lean: CGFloat
  /// The farthest the dot goes from the middle following a finger, as a knob does: short of the arrowheads.
  let travel: CGFloat
  /// The ring round the dot while an arrow goes, in the accent.
  let dotRing: CGFloat
  /// The dot's shadow, which sets the white dot off a light well.
  let dotShadow: CGFloat
  /// The arc's middle line from the well's middle.
  let arc: CGFloat
  /// The arc's thickness.
  let arcWidth: CGFloat

  /// On the dial, 132 pt across at the default text size: arrowheads 20 by 12 pt, the size of a glyph on the row, so
  /// the arrow going reads at a glance; those not going quieter than the key's, so the lit one leads; a dot 36 pt
  /// across that leans 16 pt, far enough to see past the arc, and stays 8.6 pt clear of the arrowhead.
  static let dial = JoystickLook(
    headTip: 0.09,
    headWidth: 0.15,
    headDepth: 0.09,
    headInk: 0.55,
    dot: 0.27,
    lean: 0.12,
    travel: 0.17,
    dotRing: 0.02,
    dotShadow: 0.03,
    arc: 0.44,
    arcWidth: 0.035
  )

  /// How far round from its arrow's way the arc reaches either side: just short of an eighth of a turn, so it holds its
  /// arrow's whole side of the well and stops short of the diagonals.
  static let arcSpread = Angle.degrees(44)
  /// An arrowhead's ink under Increase Contrast, whatever the look: the label colour at full strength.
  static let contrastHeadInk = 1.0
  /// The ring round the dot, of the accent.
  static let dotRingInk = 0.6
  /// The dot's shadow's strength.
  static let dotShadowInk = 0.25

  /// One arrowhead: a solid triangle pointing out toward its arrow, its tip ``headTip`` in from the well's edge.
  ///
  /// - Parameters:
  ///   - toward: The way its arrow points from the middle, round from the right as the system's angles go.
  ///   - rect: The well's frame.
  /// - Returns: The triangle.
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

  /// The look under Increase Contrast: every arrowhead at full strength.
  var contrasted: JoystickLook {
    JoystickLook(
      headTip: headTip,
      headWidth: headWidth,
      headDepth: headDepth,
      headInk: Self.contrastHeadInk,
      dot: dot,
      lean: lean,
      travel: travel,
      dotRing: dotRing,
      dotShadow: dotShadow,
      arc: arc,
      arcWidth: arcWidth
    )
  }

  /// Where the joystick's knob stands for a finger `translation` from where it landed: the way the finger went, as far
  /// as it went of ``KeyRowLayout/knobReach``, and at the edge from there on, so the knob follows the finger without a
  /// jump and stops at the rim.
  ///
  /// - Parameter translation: How far the finger is from where it landed, across and down.
  /// - Returns: The knob's lean, its length from none at the middle to one at the edge.
  static func knob(_ translation: CGSize) -> CGSize {
    let distance = hypot(translation.width, translation.height)
    guard distance > .zero else {
      return .zero
    }
    let share = min(distance, KeyRowLayout.knobReach) / distance / KeyRowLayout.knobReach
    return CGSize(width: translation.width * share, height: translation.height * share)
  }

  /// Where the dot stands from the well's middle while a finger holds the knob (``knob(_:)``): as far along its
  /// ``travel`` as the knob leans; at the middle under Reduce Motion, where the lit arrowhead says which arrow goes.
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
  /// always under Reduce Motion, where the lit arrowhead and its arc say which arrow goes.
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
