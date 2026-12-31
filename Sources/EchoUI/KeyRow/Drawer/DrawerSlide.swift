import SwiftUI

/// A card on the keys moved toward them, as far as it is long that way and a little past it (``KeysDrawer``).
struct DrawerSlide: GeometryEffect {
  /// The share of the way it is out of its place: none where it stands, all of it behind the keys.
  var share: CGFloat
  /// Where the keys are from the card.
  let keys: Edge
  /// How far past its own length it goes.
  let past: CGFloat

  var animatableData: CGFloat {
    get { share }
    set { share = newValue }
  }

  func effectValue(size: CGSize) -> ProjectionTransform {
    let way = keys.way(size.width + past, size.height + past)
    return ProjectionTransform(CGAffineTransform(translationX: way.width * share, y: way.height * share))
  }
}
