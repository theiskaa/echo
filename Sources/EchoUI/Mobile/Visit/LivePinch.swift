import SwiftUI

/// How many times Fit a pinch has the picture as the fingers move it, ahead of the window's state, which takes a zoom
/// only as it settles: the pad under the picture follows it at each refresh (``PadRoom``), and only the pad reads it,
/// so a pinch draws nothing else of the window again. Nil while no pinch moves.
@MainActor
@Observable
public final class LivePinch {
  /// The pinch's zoom, as many times Fit; nil while no pinch moves.
  public var zoom: CGFloat?

  /// No pinch moving.
  public init() {}
}
