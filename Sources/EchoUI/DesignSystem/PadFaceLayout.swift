import SwiftUI

/// The sizes of the trackpad's face under the picture, as each look makes it: its shape, the slab's chamfer, sheen and
/// shadow, the well's shade and lip, and the glass's tray, rim and shadow.
enum PadFaceLayout {
  /// The pad's shape: the picture's corner, so the two read as one pair, edge over edge.
  static let shape = RoundedRectangle(cornerRadius: TouchLayout.padCorner, style: .continuous)
  /// The slab's machined chamfer round its face, as a Magic Trackpad's: how wide at its top and sides, and at its
  /// foot, where the lower lip shows a little more of it, as seen from just above.
  static let chamfer: CGFloat = 2.5
  static let chamferFoot: CGFloat = 4
  /// The slab's face inside its chamfer.
  static let slabFace = RoundedRectangle(cornerRadius: TouchLayout.padCorner - chamfer, style: .continuous)
  /// Where down the chamfer its light turns to its lower lip's shade.
  static let chamferTurn = 0.45
  /// The slab's shadow on the page: how far it spreads and falls.
  static let slabShadowRadius: CGFloat = 12
  static let slabShadowDrop: CGFloat = 9
  /// The slab's tight shadow where it meets the page.
  static let slabContactRadius: CGFloat = 1
  static let slabContactDrop: CGFloat = 1
  /// The faint sheen across the slab's glass: where across it the band of light starts, peaks and ends.
  static let sheen: [CGFloat] = [0.28, 0.42, 0.56]
  /// The well's shade inside its top edge: how far it spreads and falls.
  static let wellShadeRadius: CGFloat = 6
  static let wellShadeDrop: CGFloat = 5
  /// The light along the well's lower lip: how wide, and from how far down the well it starts.
  static let lip: CGFloat = 2
  static let lipStart = UnitPoint(x: 0.5, y: 0.7)
  /// The well's crisp rim.
  static let rim: CGFloat = 1
  /// How far in from the pad's edge the glass pane rests in its tray, and the pane itself.
  static let glassInset: CGFloat = 6
  static let glassPane = RoundedRectangle(cornerRadius: TouchLayout.padCorner - glassInset, style: .continuous)
  /// The glass's lit rim: how wide, and where round it the light is brightest.
  static let glassRim: CGFloat = 1.5
  static let glassRimAngles = rimAngles(Colors.padGlassRim)
  /// The tray's shadow on the page.
  static let glassShadowRadius: CGFloat = 12
  static let glassShadowDrop: CGFloat = 8

  // A rim's light round a pane, brightest at its upper left and lower right, fading to the same light unseen between,
  // so no stop blends through black.
  private static func rimAngles(_ light: Color) -> [Gradient.Stop] {
    let unseen = light.opacity(.zero)
    return [
      .init(color: unseen, location: .zero),
      .init(color: light, location: 0.125),
      .init(color: unseen, location: 0.32),
      .init(color: unseen, location: 0.43),
      .init(color: light, location: 0.625),
      .init(color: unseen, location: 0.82),
      .init(color: unseen, location: 1),
    ]
  }
}
