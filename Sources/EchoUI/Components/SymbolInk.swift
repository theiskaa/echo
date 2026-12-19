import SwiftUI

/// A symbol's ink: the pixels it covers, and where it goes to fit a box and sit at a centre. A symbol's box isn't
/// centred on its ink, and its margins differ from symbol to symbol, so a symbol placed by its box can sit off centre
/// and two of one box size can look two sizes; placed by its ink, it does neither.
enum SymbolInk {
  /// The bounds of the pixels any of whose bytes is above ``TileLayout/inkFloor``, in `pixels` drawn rows from the top,
  /// `bytesPerPixel` bytes a pixel; nil where none is.
  static func bounds(of pixels: [UInt8], bytesPerRow: Int, bytesPerPixel: Int) -> CGRect? {
    guard bytesPerRow > 0, bytesPerPixel > 0 else {
      return nil
    }
    let rows = pixels.count / bytesPerRow
    let columns = bytesPerRow / bytesPerPixel
    var left = Int.max
    var right = Int.min
    var top = Int.max
    var bottom = Int.min
    for row in 0..<rows {
      for column in 0..<columns {
        let start = row * bytesPerRow + column * bytesPerPixel
        guard pixels[start..<start + bytesPerPixel].contains(where: { $0 > TileLayout.inkFloor }) else {
          continue
        }
        left = min(left, column)
        right = max(right, column)
        top = min(top, row)
        bottom = max(bottom, row)
      }
    }
    guard left <= right else {
      return nil
    }
    return CGRect(x: left, y: top, width: right + 1 - left, height: bottom + 1 - top)
  }

  /// Where ink of `size` goes to be as large as fits `box` and sit at the centre of `area`.
  static func placed(_ size: CGSize, fitting box: CGSize, in area: CGSize) -> CGRect {
    guard size.width > 0, size.height > 0 else {
      return .zero
    }
    let growth = min(box.width / size.width, box.height / size.height)
    let fitted = CGSize(width: size.width * growth, height: size.height * growth)
    return CGRect(
      x: (area.width - fitted.width) / 2,
      y: (area.height - fitted.height) / 2,
      width: fitted.width,
      height: fitted.height
    )
  }
}
