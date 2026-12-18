import SwiftUI

/// The sizes of the trackpad's face under the picture, as each look makes it: its shape, the slab's side and shadow,
/// the light along its edges and the well's shade.
enum PadFaceLayout {
  /// The pad's shape: the picture's corner, so the two read as one pair, edge over edge.
  static let shape = RoundedRectangle(cornerRadius: TouchLayout.padCorner, style: .continuous)
  /// How much of the slab's side shows under its top face: a Magic Trackpad's edge seen from just above.
  static let slabSide: CGFloat = 6
  /// The slab's shadow on the page: how far it spreads and falls, as a card's a step lower.
  static let slabShadowRadius: CGFloat = 12
  static let slabShadowDrop: CGFloat = 8
  /// The slab's tight shadow where it meets the page.
  static let slabContactRadius: CGFloat = 1
  static let slabContactDrop: CGFloat = 1
  /// The light along the top of a face: how wide, and how far down the face it fades out by.
  static let shine: CGFloat = 1
  static let shineEnd = UnitPoint(x: 0.5, y: 0.35)
  /// The well's shade inside its top edge: how far it spreads and falls.
  static let wellShadeRadius: CGFloat = 6
  static let wellShadeDrop: CGFloat = 3
  /// The light along the well's lower lip: how wide, and from how far down the face it starts.
  static let lip: CGFloat = 1.5
  static let lipStart = UnitPoint(x: 0.5, y: 0.6)
  /// The glass's lit rim: how wide, and where round it the light is brightest, at its upper left and lower right as
  /// the system's glass catches it.
  static let glassRim: CGFloat = 1.5
  static let glassRimAngles: [Gradient.Stop] = [
    .init(color: .clear, location: 0),
    .init(color: Colors.padGlassRim, location: 0.125),
    .init(color: .clear, location: 0.32),
    .init(color: .clear, location: 0.43),
    .init(color: Colors.padGlassRim, location: 0.625),
    .init(color: .clear, location: 0.82),
    .init(color: .clear, location: 1),
  ]
  /// The glass's shadow on the page.
  static let glassShadowRadius: CGFloat = 10
  static let glassShadowDrop: CGFloat = 6
}
