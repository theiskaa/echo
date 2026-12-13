import CoreGraphics
import EchoUI
import EchoWire

/// Where the picture sits on the stage. At Fit it is as large as fits the stage, at its top, in the screen's own pixels
/// (``StagePixels``); zoomed it is the Mac's display at the zoom, its points times the zoom in this screen's points,
/// scrolling in the stage, at the stage's top and centred across while smaller than it. The stage rounds its corner at
/// both. Its size in points is its pixels over the screen's scale, and its margins are whole pixels, so every pixel of
/// it lands on one of the screen's. The Mac is asked for the picture's pixels, or its display's own where those are
/// fewer, as it never makes its picture larger. The layer the picture is drawn into stands over the part of the display
/// its pictures show, on whole pixels too. Pure, so it is tested without a screen.
nonisolated struct StageLayout: Equatable {
  /// The picture's size, in points.
  let size: CGSize
  /// The size in pixels the picture is drawn at.
  let pixels: CGSize
  /// The size in pixels the Mac is asked for all of its display: the picture's, or zoomed the display's where those
  /// are fewer.
  let viewport: CGSize
  /// The room on each side of the picture while it is smaller than the stage, across and down, in points: none down,
  /// as the picture stands at the stage's top.
  let margin: CGSize
  /// Whether the picture fits the stage, at Fit; zoomed it scrolls in it.
  let fits: Bool
  /// The picture's size at Fit, in points, zoomed or not.
  let fitted: CGSize
  // The screen's pixels per point as the panel draws them.
  private let nativeScale: CGFloat

  /// Lays the picture out.
  ///
  /// - Parameters:
  ///   - room: The stage's size, in points.
  ///   - zoom: The zoom, in screen points for each of the Mac's points; nil at Fit.
  ///   - display: The shown display's size in pixels, once known.
  ///   - points: The shown display's size in the Mac's points, once known.
  ///   - nativeScale: The screen's pixels per point as the panel draws them; nothing is laid out until it is known.
  init(room: CGSize, zoom: CGFloat?, display: CGSize?, points: CGSize?, nativeScale: CGFloat) {
    let known = display.flatMap { $0.width > 0 && $0.height > 0 ? $0 : nil }
    let zoomed = zoom.flatMap { zoom in points.map { CGSize(width: $0.width * zoom, height: $0.height * zoom) } }
    let actual = known.flatMap { known in zoomed.map { (display: known, picture: $0) } }
    fits = actual == nil
    self.nativeScale = nativeScale
    guard nativeScale > 0 else {
      (size, pixels, viewport, margin, fitted) = (.zero, .zero, .zero, .zero, .zero)
      return
    }
    let fit = StagePixels.of(
      known.map { PictureFit.frame(display: $0, in: room, top: true).size } ?? room,
      nativeScale: nativeScale
    )
    fitted = CGSize(width: fit.width / nativeScale, height: fit.height / nativeScale)
    let drawn = actual.map { StagePixels.of($0.picture, nativeScale: nativeScale) } ?? fit
    pixels = drawn
    let larger = actual.flatMap { drawn.width > $0.display.width || drawn.height > $0.display.height ? $0 : nil }
    viewport = larger?.display ?? drawn
    size = CGSize(width: drawn.width / nativeScale, height: drawn.height / nativeScale)
    let across = Self.wholePixels(max(.zero, (room.width - size.width) / 2), nativeScale: nativeScale)
    margin = CGSize(width: across, height: .zero)
  }

  /// Two fingers' travel on the trackpad, or their speed, as it would be over the picture at its size now: what they
  /// move scrolls the Mac as far zoomed as at Fit, as a Mac's own trackpad scrolls its pages as far whatever the zoom.
  ///
  /// - Parameter travel: The travel or speed, in the stage's points.
  /// - Returns: It over the picture now; unchanged while the picture has no size at Fit.
  func padTravel(_ travel: CGPoint) -> CGPoint {
    guard fitted.width > 0, fitted.height > 0 else {
      return travel
    }
    return CGPoint(x: travel.x * size.width / fitted.width, y: travel.y * size.height / fitted.height)
  }

  /// The scroll view's offset nearest to `wanted` that keeps the picture in the stage: zoomed no farther than its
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

  /// Where the layer stands in the picture, and its pixels, for pictures of a part of the display: over that part, on
  /// whole pixels; over all of the picture for all of the display.
  ///
  /// - Parameter region: The part the pictures show; nil for all of the display.
  /// - Returns: The layer's frame in the picture's points, and its pixels.
  func layer(for region: Region?) -> (frame: CGRect, pixels: CGSize) {
    guard let region, nativeScale > 0 else {
      return (CGRect(origin: .zero, size: size), pixels)
    }
    let left = round(Pointer.share(region.x) * pixels.width)
    let top = round(Pointer.share(region.y) * pixels.height)
    let right = round(Pointer.share(region.x + region.width) * pixels.width)
    let bottom = round(Pointer.share(region.y + region.height) * pixels.height)
    let part = CGSize(width: right - left, height: bottom - top)
    let frame = CGRect(
      x: left / nativeScale,
      y: top / nativeScale,
      width: part.width / nativeScale,
      height: part.height / nativeScale
    )
    return (frame, part)
  }

  private static func wholePixels(_ points: CGFloat, nativeScale: CGFloat) -> CGFloat {
    let pixels = points * nativeScale
    return pixels.rounded(.down) / nativeScale
  }
}
