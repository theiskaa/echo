import SwiftUI

/// How a zoom has the picture as it moves, ahead of the window's state, which takes a zoom only as it settles: the pad
/// under the picture (``PadRoom``) and the button at its corner (``PictureCorner``) follow it at each refresh, and only
/// they read it, so a zoom draws nothing else of the window again.
@MainActor
@Observable
public final class LivePinch {
  /// The pinch's zoom, as many times Fit; nil while no pinch moves.
  public var zoom: CGFloat?
  /// The bottom right corner of what shows of the picture, in its room, in points; nil while no zoom moves, by fingers
  /// or as it settles.
  public var corner: CGPoint?

  /// No zoom moving.
  public init() {}
}
