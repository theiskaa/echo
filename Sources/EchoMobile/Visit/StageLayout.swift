import CoreGraphics
import EchoUI

/// Where the picture sits on the stage. At Fit it is as large as the stage, in the screen's own pixels
/// (``StagePixels``), its own corner rounded; at 100% it is one of the Mac's pixels to each pixel of this screen,
/// scrolling in the stage, whose corner is rounded instead, and centred while smaller than the stage. Its size in
/// points is its pixels over the screen's scale, and its margins are whole pixels, so every pixel of it lands on one of
/// the screen's. Pure, so it is tested without a screen.
nonisolated struct StageLayout: Equatable {
  /// The picture's size, in points.
  let size: CGSize
  /// The size in pixels the picture is drawn at.
  let pixels: CGSize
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
  ///   - nativeScale: The screen's pixels per point as the panel draws them; nothing is laid out until it is known.
  init(room: CGSize, scale: ViewerScale, display: CGSize?, nativeScale: CGFloat) {
    let actual = scale == .actual ? display.flatMap { $0.width > 0 && $0.height > 0 ? $0 : nil } : nil
    roundsPicture = actual == nil
    guard nativeScale > 0 else {
      (size, pixels, margin) = (.zero, .zero, .zero)
      return
    }
    pixels = actual ?? StagePixels.of(room, nativeScale: nativeScale)
    size = CGSize(width: pixels.width / nativeScale, height: pixels.height / nativeScale)
    margin = CGSize(
      width: Self.wholePixels(max(.zero, (room.width - size.width) / 2), nativeScale: nativeScale),
      height: Self.wholePixels(max(.zero, (room.height - size.height) / 2), nativeScale: nativeScale)
    )
  }

  private static func wholePixels(_ points: CGFloat, nativeScale: CGFloat) -> CGFloat {
    let pixels = points * nativeScale
    return pixels.rounded(.down) / nativeScale
  }
}
