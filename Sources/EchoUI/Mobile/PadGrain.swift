import SwiftUI

/// The pad's fine grain, as a Mac trackpad's matte glass: one tile of scattered grains, made once for each appearance
/// and repeated across the pad as its fill, so drawing the pad costs one fill and no frame works it out again. Each
/// grain is a pixel of the screen, dark on the light pad and light on the dark one, its strength scattered evenly up to
/// the palette's. The same grain every time, so the pad never shimmers as it is drawn again.
@MainActor
enum PadGrain {
  /// The light pad's tile.
  static let light = tile(ink: 0, strength: Palette.padGrainLight)
  /// The dark pad's tile.
  static let dark = tile(ink: 1, strength: Palette.padGrainDark)

  /// The tile for an appearance, as an image of the screen's pixels.
  ///
  /// - Parameters:
  ///   - scheme: The appearance.
  ///   - scale: The screen's pixels for each point.
  /// - Returns: The image; nil where it couldn't be made.
  static func image(_ scheme: ColorScheme, scale: CGFloat) -> Image? {
    let tile = scheme == .dark ? dark : light
    return tile.map { Image(decorative: $0, scale: scale) }
  }

  // A tile of grains of one ink, black or white, each as strong as a share of `strength` the same seed always gives,
  // drawn once into an image of the tile's pixels.
  private static func tile(ink: Double, strength: Double) -> CGImage? {
    let side = TouchLayout.padGrainTile
    let shares = GrainScatter.shares(side * side)
    let grains = Canvas { context, _ in
      for (pixel, share) in shares.enumerated() {
        let grain = CGRect(x: pixel % side, y: pixel / side, width: 1, height: 1)
        context.fill(Path(grain), with: .color(Color(white: ink, opacity: share * strength)))
      }
    }
    .frame(width: CGFloat(side), height: CGFloat(side))
    let renderer = ImageRenderer(content: grains)
    renderer.scale = 1
    return renderer.cgImage
  }
}
