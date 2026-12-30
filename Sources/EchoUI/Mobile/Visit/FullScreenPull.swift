import SwiftUI

/// The finger sliding what a side of full screen brings in, or pushing it back out, as it moves, ahead of the window's
/// state, which takes it only as the finger lifts: only the side it moves reads how far, so a pull draws nothing else
/// of the window again.
@MainActor
@Observable
public final class FullScreenPull {
  /// The side being moved; nil while none is.
  public var side: StageStand.Side?
  /// How far it was moved in from where it stood, in points; less than nothing outward.
  public var inward: CGFloat = 0
  /// How far each side goes from out of sight to its place, in points, as last drawn: what a finger's way is weighed
  /// against.
  @ObservationIgnored public var travel: [StageStand.Side: CGFloat] = [:]

  /// Nothing being moved.
  public init() {}
}
