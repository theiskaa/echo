import SwiftUI

/// One tile of the trackpad's etching: fine specks, as an etched glass trackpad's, each its own size and strength,
/// drawn once for an appearance and a screen's scale and repeated across the face as its fill, so drawing the pad
/// costs one fill and no frame works it out again. The specks are dark ink on the light pad and light ink on the dark
/// one, scattered the same every time (``GrainScatter``), so the face never shimmers as it is drawn again; their cells
/// divide the tile, so no seam shows where it repeats.
@MainActor
enum PadEtching {
  /// The tile, as an image in points.
  ///
  /// - Parameters:
  ///   - dark: Whether the pad is dark.
  ///   - scale: The screen's pixels for each point.
  /// - Returns: The image; nil where it couldn't be made.
  static func image(dark: Bool, scale: CGFloat) -> Image? {
    let side = PadFaceLayout.tile
    let ink = Color(white: dark ? 1 : .zero)
    let strength = dark ? Colors.padEtching.dark : Colors.padEtching.light
    let specks = Canvas { context, _ in
      etch(&context, ink: ink, strength: strength)
    }
    .frame(width: side, height: side)
    let renderer = ImageRenderer(content: specks)
    renderer.scale = scale
    guard let made = renderer.cgImage else {
      return nil
    }
    return Image(decorative: made, scale: scale)
  }

  // One speck in each cell of a fine grid, set apart inside it, each of its own width and strength.
  private static func etch(_ context: inout GraphicsContext, ink: Color, strength: Double) {
    let step = PadFaceLayout.speckStep
    let fit = PadFaceLayout.tile / step
    let count = Int(fit.rounded())
    let cells = count * count
    var shares = GrainScatter.shares(cells * PadFaceLayout.speckShares)
      .makeIterator()
    let least = PadFaceLayout.speckLeast
    let range = PadFaceLayout.speckMost - least
    for cell in 0..<cells {
      guard let across = shares.next(), let down = shares.next(), let size = shares.next(), let depth = shares.next()
      else {
        return
      }
      let width = least + range * size
      let room = step - width
      let speck = CGRect(
        x: CGFloat(cell % count) * step + room * across,
        y: CGFloat(cell / count) * step + room * down,
        width: width,
        height: width
      )
      context.fill(Path(ellipseIn: speck), with: .color(ink.opacity((depth + 1) / 2 * strength)))
    }
  }
}
