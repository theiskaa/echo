import SwiftUI

/// One tile of a trackpad texture, drawn once for an appearance and a screen's scale and repeated across the face as
/// its fill, so drawing the pad costs one fill and no frame works it out again. Marks are dark ink on the light pad and
/// light ink on the dark one, scattered the same every time (``GrainScatter``), so the face never shimmers as it is
/// drawn again. Each texture's steps divide the tile, so no seam shows where it repeats.
@MainActor
enum PadTextureTile {
  /// The tile for a texture, as an image in points.
  ///
  /// - Parameters:
  ///   - texture: The texture; today's draws none here.
  ///   - dark: Whether the pad is dark.
  ///   - scale: The screen's pixels for each point.
  /// - Returns: The image; nil for today's, or where it couldn't be made.
  static func image(_ texture: PadTexture, dark: Bool, scale: CGFloat) -> Image? {
    let side = PadFaceLayout.tile
    let ink = Color(white: dark ? 1 : .zero)
    let marks = Canvas { context, _ in
      switch texture {
      case .today:
        break
      case .grain:
        grain(&context, ink: ink, strength: strength(Colors.padTextureGrain, dark: dark), scale: scale)
      case .dots:
        dots(&context, ink: ink.opacity(strength(Colors.padTextureDots, dark: dark)))
      case .lines:
        lines(&context, ink: ink.opacity(strength(Colors.padTextureLines, dark: dark)))
      case .etched:
        etched(&context, ink: ink, strength: strength(Colors.padTextureEtched, dark: dark))
      }
    }
    .frame(width: side, height: side)
    let renderer = ImageRenderer(content: marks)
    renderer.scale = scale
    guard texture != .today, let made = renderer.cgImage else {
      return nil
    }
    return Image(decorative: made, scale: scale)
  }

  // An appearance's strength of a texture's marks.
  private static func strength(_ both: (light: Double, dark: Double), dark: Bool) -> Double {
    dark ? both.dark : both.light
  }

  // How many steps of a length fit across the tile.
  private static func steps(by step: CGFloat) -> Int {
    let fit = PadFaceLayout.tile / step
    return Int(fit.rounded())
  }

  // A grain in every pixel of the screen, each as strong as a share of `strength`.
  private static func grain(_ context: inout GraphicsContext, ink: Color, strength: Double, scale: CGFloat) {
    let pixels = steps(by: 1 / scale)
    let pixel = 1 / scale
    let shares = GrainScatter.shares(pixels * pixels)
    for (index, share) in shares.enumerated() {
      let spot = CGRect(
        x: CGFloat(index % pixels) * pixel,
        y: CGFloat(index / pixels) * pixel,
        width: pixel,
        height: pixel
      )
      context.fill(Path(spot), with: .color(ink.opacity(share * strength)))
    }
  }

  // A dot in the middle of every step of a square grid.
  private static func dots(_ context: inout GraphicsContext, ink: Color) {
    let step = PadFaceLayout.dotStep
    let count = steps(by: step)
    let width = PadFaceLayout.dot
    var path = Path()
    for row in 0..<count {
      for column in 0..<count {
        let middle = CGPoint(x: CGFloat(column) * step + step / 2, y: CGFloat(row) * step + step / 2)
        path.addEllipse(in: CGRect(x: middle.x - width / 2, y: middle.y - width / 2, width: width, height: width))
      }
    }
    context.fill(path, with: .color(ink))
  }

  // Lines from upper left to lower right, a step apart across the tile, which carry on into the next tile.
  private static func lines(_ context: inout GraphicsContext, ink: Color) {
    let side = PadFaceLayout.tile
    let step = PadFaceLayout.lineStep
    let count = steps(by: step)
    var path = Path()
    for index in -count...count {
      let start = CGFloat(index) * step
      path.move(to: CGPoint(x: start, y: .zero))
      path.addLine(to: CGPoint(x: start + side, y: side))
    }
    context.stroke(path, with: .color(ink), lineWidth: PadFaceLayout.line)
  }

  // One speck in each cell of a fine grid, set apart inside it, each of its own width and strength.
  private static func etched(_ context: inout GraphicsContext, ink: Color, strength: Double) {
    let step = PadFaceLayout.speckStep
    let count = steps(by: step)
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
