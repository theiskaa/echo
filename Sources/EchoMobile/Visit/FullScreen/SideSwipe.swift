import CoreGraphics
import EchoUI

/// One finger's swipe at a side of the picture in full screen: in from the glass's edge, which brings what waits there,
/// or back out from what stands there. Every other finger is the Mac's. Pure.
nonisolated enum SideSwipe {
  /// How far in from the glass's edge a finger may land and bring what waits there, in points: as far as the one that
  /// goes back a page lands on the ordinary page (``StageRules/backEdge``). Unmeasured.
  static let band = StageRules.backEdge
  /// How far from the glass's edge past what stands at a side a finger may land and push it back out, in points: the
  /// least a touch target takes. Unmeasured.
  static let beside: CGFloat = 44
  /// How much of its way a side must have come, or gone, to go on by itself once the finger lifts. Unmeasured: under a
  /// half, as the finger already said which way.
  static let enough: CGFloat = 0.4
  /// How fast a finger that lifts throws a side the rest of its way however short it came, in points a second.
  /// Unmeasured: slower than a flick that scrolls, as a side has little way to go.
  static let flick: CGFloat = 250
  /// How far a finger comes in for a side that does something and shows nothing, in points: about as far as one that
  /// brings a side's keys. Unmeasured.
  static let acts: CGFloat = 80

  /// The side a finger that landed here and moved so swipes at: across more than along, in from the edge for what
  /// waits, or out from beside what stands.
  ///
  /// - Parameters:
  ///   - landing: How far across the glass it landed.
  ///   - moved: How far it moved since.
  ///   - width: How wide the glass is.
  ///   - swipes: What each side takes.
  ///   - reach: How far in from the glass's edge what a side brings reaches.
  /// - Returns: The side; nil for a finger that is the Mac's.
  static func side(
    from landing: CGFloat,
    moved: CGPoint,
    width: CGFloat,
    swipes: FullScreenSwipes,
    reach: (StageStand.Side) -> CGFloat
  ) -> StageStand.Side? {
    guard abs(moved.x) > abs(moved.y) else {
      return nil
    }
    return [StageStand.Side.leading, .trailing]
      .first { side in
        let inset = side == .leading ? landing : width - landing
        let inward = inward(moved.x, at: side)
        return switch swipes[side] {
        case nil: false
        case .acts, .slides(isOut: false): inset <= band && inward > 0
        case .slides(isOut: true): inset <= reach(side) + beside && inward < 0
        }
      }
  }

  /// Whether a finger that lands here may be swiping at a side, so what it does waits for its first move.
  ///
  /// - Parameters:
  ///   - landing: How far across the glass it lands.
  ///   - width: How wide the glass is.
  ///   - swipes: What each side takes.
  /// - Returns: Whether it may.
  static func mayBegin(at landing: CGFloat, width: CGFloat, swipes: FullScreenSwipes) -> Bool {
    landing <= band && swipes.leading != nil || width - landing <= band && swipes.trailing != nil
  }

  /// How far in a finger's way across the glass moves a side.
  ///
  /// - Parameters:
  ///   - across: Its way across, to the right.
  ///   - side: The side.
  /// - Returns: How far in; less than nothing outward.
  static func inward(_ across: CGFloat, at side: StageStand.Side) -> CGFloat {
    switch side {
    case .leading: across
    case .trailing: -across
    }
  }

  /// Whether a side stands once the finger that moved it lifts: thrown the way a flick goes, else where it came far
  /// enough, or didn't go far enough.
  ///
  /// - Parameters:
  ///   - inward: How far in the finger moved it.
  ///   - speed: How fast it moves in as it lifts, in points a second.
  ///   - isOut: Whether it stood as the finger landed.
  ///   - travel: How far it goes from out of sight to its place.
  /// - Returns: Whether it stands.
  static func stands(inward: CGFloat, speed: CGFloat, isOut: Bool, travel: CGFloat) -> Bool {
    guard abs(speed) < flick else {
      return speed > 0
    }
    return isOut ? -inward < travel * enough : inward > travel * enough
  }
}
