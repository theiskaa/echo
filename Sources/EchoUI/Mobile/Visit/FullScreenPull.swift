import SwiftUI

/// The finger sliding full screen's two sides in, or pushing them back out, as it moves, ahead of the window's state,
/// which takes it only as the finger lifts: only the sides read how far, so a pull draws nothing else of the window
/// again. Both move as far, each from its own edge.
@MainActor
@Observable
public final class FullScreenPull {
  /// The side the finger moves them from; nil while none does.
  public var side: StageStand.Side?
  /// How far each was moved in from where it stood, in points; less than nothing outward.
  public var inward: CGFloat = 0
  /// How far in from the glass's edge what stands at each side reaches, in points, as last drawn.
  @ObservationIgnored public var reach: [StageStand.Side: CGFloat] = [:]
  /// How far a side goes from out of sight to its place, in points, the same for both, so they move as one: what a
  /// finger's way is weighed against.
  public var travel: CGFloat {
    FullScreenLayout.travel(reach)
  }

  /// Nothing being moved.
  public init() {}
}
