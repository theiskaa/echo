import EchoModel
import SwiftUI

/// Each symbol as ``IconTile`` draws it, drawn once for each glyph box, finely, and cut to its ink, so the tile can fit
/// and centre the ink itself rather than the symbol's box. The tile draws this picture, the one measured: an app's
/// window and a picture of the same view each put a symbol's ink a little differently in its box. Kept for every later
/// tile.
@MainActor
enum TileGlyph {
  private struct Key: Hashable {
    var symbol: String
    var width: CGFloat
    var height: CGFloat
  }

  private static var drawn: [Key: CGImage] = [:]

  /// The symbol drawn white in `box`, cut to its ink, at ``TileLayout/inkScale`` pixels a point; nil for a symbol that
  /// draws nothing.
  static func ink(of symbol: String, in box: CGSize) -> CGImage? {
    // Checked here, as EchoUI is built without Swift's own check (Package.swift) and this changes what tiles share.
    MainActor.preconditionIsolated()
    let key = Key(symbol: symbol, width: box.width, height: box.height)
    if let image = drawn[key] {
      return image
    }
    let image = draw(symbol, in: box)
    drawn[key] = image
    return image
  }

  @ViewBuilder private static func glyph(_ symbol: String) -> some View {
    if symbol == MacIcon.omarchy.symbol {
      OmarchyMark()
    } else {
      Image(systemName: symbol)
        .resizable()
        .scaledToFit()
        .symbolVariant(.fill)
        .fontWeight(TileLayout.glyphWeight)
    }
  }

  private static func draw(_ symbol: String, in box: CGSize) -> CGImage? {
    let renderer = ImageRenderer(
      content: glyph(symbol)
        .foregroundStyle(Colors.onAccent)
        .frame(width: box.width, height: box.height)
    )
    renderer.scale = TileLayout.inkScale
    guard
      let image = renderer.cgImage,
      image.bitsPerComponent == UInt8.bitWidth,
      let pixels = image.dataProvider?.data as Data?,
      let ink = SymbolInk.bounds(
        of: [UInt8](pixels),
        bytesPerRow: image.bytesPerRow,
        bytesPerPixel: image.bitsPerPixel / UInt8.bitWidth
      )
    else {
      return nil
    }
    return image.cropping(to: ink)
  }
}
