import CoreGraphics
import EchoUI

/// Where the picture sits on the stage. At Fit it is as large as the stage, in the screen's own pixels
/// (``StagePixels``), its own corner rounded; at 100% it is the Mac at its own size, one of its points to each point of
/// this screen, or as large as fits the stage when the Mac is smaller than that, so it is never smaller than at Fit. At
/// 100% it scrolls in the stage, whose corner is rounded instead, and is centred while smaller than the stage. Its size
/// in points is its pixels over the screen's scale, and its margins are whole pixels, so every pixel of it lands on one
/// of the screen's. The Mac is asked for the picture's pixels, or its display's own where those are fewer, as it never
/// makes its picture larger. Pure, so it is tested without a screen.
nonisolated struct StageLayout: Equatable {
  /// The picture's size, in points.
  let size: CGSize
  /// The size in pixels the picture is drawn at.
  let pixels: CGSize
  /// The size in pixels the Mac is asked for: the picture's, or at 100% the display's where those are fewer.
  let viewport: CGSize
  /// The room on each side of the picture while it is smaller than the stage, across and down, in points.
  let margin: CGSize
  /// Whether the picture's own corner is rounded, at Fit; at 100% the stage's is, and the picture scrolls in it.
  let roundsPicture: Bool

  /// Lays the picture out.
  ///
  /// - Parameters:
  ///   - room: The stage's size, in points.
  ///   - scale: Fit, or 100%.
  ///   - display: The shown display's size in pixels, once known.
  ///   - points: The shown display's size in the Mac's points, once known.
  ///   - nativeScale: The screen's pixels per point as the panel draws them; nothing is laid out until it is known.
  init(room: CGSize, scale: ViewerScale, display: CGSize?, points: CGSize?, nativeScale: CGFloat) {
    let actual = scale == .actual ? display.flatMap { $0.width > 0 && $0.height > 0 ? $0 : nil } : nil
    roundsPicture = actual == nil
    guard nativeScale > 0 else {
      (size, pixels, viewport, margin) = (.zero, .zero, .zero, .zero)
      return
    }
    let fitted = StagePixels.of(
      actual.map { PictureFit.frame(display: $0, in: room).size } ?? room,
      nativeScale: nativeScale
    )
    let own = StagePixels.of(points ?? .zero, nativeScale: nativeScale)
    let drawn = actual != nil && (own.width > fitted.width || own.height > fitted.height) ? own : fitted
    pixels = drawn
    viewport = actual.flatMap { drawn.width > $0.width || drawn.height > $0.height ? $0 : nil } ?? drawn
    size = CGSize(width: drawn.width / nativeScale, height: drawn.height / nativeScale)
    margin = CGSize(
      width: Self.wholePixels(max(.zero, (room.width - size.width) / 2), nativeScale: nativeScale),
      height: Self.wholePixels(max(.zero, (room.height - size.height) / 2), nativeScale: nativeScale)
    )
  }

  /// The scroll view's offset nearest to `wanted` that keeps the picture in the stage: at 100% no farther than its
  /// edges, with the margins either side while it is smaller than the stage.
  ///
  /// - Parameters:
  ///   - wanted: The offset asked for.
  ///   - room: The stage's size, in points.
  /// - Returns: The offset.
  func offset(_ wanted: CGPoint, room: CGSize) -> CGPoint {
    let low = CGPoint(x: -margin.width, y: -margin.height)
    let high = CGPoint(
      x: max(low.x, size.width - room.width + margin.width),
      y: max(low.y, size.height - room.height + margin.height)
    )
    return CGPoint(x: min(max(wanted.x, low.x), high.x), y: min(max(wanted.y, low.y), high.y))
  }

  private static func wholePixels(_ points: CGFloat, nativeScale: CGFloat) -> CGFloat {
    let pixels = points * nativeScale
    return pixels.rounded(.down) / nativeScale
  }
}
