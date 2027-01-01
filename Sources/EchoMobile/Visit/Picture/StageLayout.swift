import CoreGraphics
import EchoFront
import EchoUI
import EchoWire

/// Where the picture sits on the stage. At Fit it is as large as fits the stage, at its top, in the screen's own pixels
/// (``StagePixels``); zoomed it is the Mac's display at the zoom, its points times the zoom in this screen's points,
/// scrolling in the stage, centred across while narrower than it, or on one side of a fold, and while shorter than what
/// shows of it at its top where it stands there at Fit, else anywhere down it, as a pinch from Fit leaves it. The stage
/// rounds its corner at both. Its size in points is its pixels over the screen's scale, and its margins are whole
/// pixels, so every pixel of it lands on one of the screen's. The Mac is asked for the picture's pixels, or its
/// display's own where those are fewer, as it never makes its picture larger. The layer the picture is drawn into
/// stands over the part of the display its pictures show, on whole pixels too. Pure, so it is tested without a screen.
nonisolated struct StageLayout: Equatable {
  /// The picture's size, in points.
  let size: CGSize
  /// The size in pixels the picture is drawn at.
  let pixels: CGSize
  /// The size in pixels the Mac is asked for all of its display: the picture's, or zoomed the display's where those
  /// are fewer.
  let viewport: CGSize
  /// The room on each side of the picture while it is smaller than the stage, across and down, in points: across, what
  /// is before it, half what the picture leaves, as it stands centred, but where a fold stands it on one side; down,
  /// all that it leaves of what shows uncovered where it may stand anywhere there, and none where it stays at the top.
  let margin: CGSize
  /// The room after the picture across, the rest of what it leaves.
  let trailing: CGFloat
  /// Whether the picture fits the stage, at Fit; zoomed it scrolls in it.
  let fits: Bool
  // The screen's pixels per point as the panel draws them.
  private let nativeScale: CGFloat

  /// Lays the picture out.
  ///
  /// - Parameters:
  ///   - room: The stage's size, in points.
  ///   - shown: How much of the stage shows uncovered, in points; all of it for nil.
  ///   - zoom: The zoom, in screen points for each of the Mac's points; nil at Fit.
  ///   - display: The shown display's size in pixels, once known.
  ///   - points: The shown display's size in the Mac's points, once known.
  ///   - nativeScale: The screen's pixels per point as the panel draws them; nothing is laid out until it is known.
  ///   - lead: The share of what a narrow picture leaves across that is before it (``PictureRoom/lead(display:)``).
  ///   - atTop: Whether a picture shorter than what shows stays at its top, rather than anywhere down it.
  init(
    room: CGSize,
    shown: CGSize? = nil,
    zoom: CGFloat?,
    display: CGSize?,
    points: CGSize?,
    nativeScale: CGFloat,
    lead: CGFloat = PictureRoom.centred,
    atTop: Bool = false
  ) {
    let known = display.flatMap { $0.width > 0 && $0.height > 0 ? $0 : nil }
    let zoomed = zoom.flatMap { zoom in points.map { CGSize(width: $0.width * zoom, height: $0.height * zoom) } }
    let actual = known.flatMap { known in zoomed.map { (display: known, picture: $0) } }
    fits = actual == nil
    self.nativeScale = nativeScale
    guard nativeScale > 0 else {
      (size, pixels, viewport, margin, trailing) = (.zero, .zero, .zero, .zero, .zero)
      return
    }
    let fitted = known.map { PictureFit.frame(display: $0, in: room, top: true).size } ?? room
    let drawn = StagePixels.of(actual?.picture ?? fitted, nativeScale: nativeScale)
    pixels = drawn
    let larger = actual.flatMap { drawn.width > $0.display.width || drawn.height > $0.display.height ? $0 : nil }
    viewport = larger?.display ?? drawn
    size = CGSize(width: drawn.width / nativeScale, height: drawn.height / nativeScale)
    let aside = max(.zero, room.width - size.width)
    let across = Self.wholePixels(aside * lead, nativeScale: nativeScale)
    trailing = Self.wholePixels(aside * (1 - lead), nativeScale: nativeScale)
    let free = max(.zero, (shown ?? room).height - size.height)
    let down = fits || atTop ? .zero : Self.wholePixels(free, nativeScale: nativeScale)
    margin = CGSize(width: across, height: down)
  }

  /// The scroll view's offset nearest to `wanted` that keeps the picture in the stage: zoomed no farther than its
  /// edges, with the margins either side while it is smaller than the stage.
  ///
  /// - Parameters:
  ///   - wanted: The offset asked for.
  ///   - room: The stage's size, in points.
  /// - Returns: The offset.
  func offset(_ wanted: CGPoint, room: CGSize) -> CGPoint {
    scroll.offset(wanted, room: room)
  }

  /// How the picture scrolls in the stage, as the rules of where a zoom rests take it.
  var scroll: PictureScroll {
    PictureScroll(size: size, margin: margin, trailing: trailing)
  }

  /// Where the layer stands in the picture, and its pixels, for pictures of a part of the display: over that part
  /// (``PartFrame``), on whole pixels at rest and as it is while a zoom moves; over all of the picture for all of the
  /// display.
  ///
  /// - Parameters:
  ///   - region: The part the pictures show; nil for all of the display.
  ///   - snapped: Whether its edges stand on whole pixels, as at rest.
  /// - Returns: The layer's frame in the picture's points, and its pixels.
  func layer(for region: Region?, snapped: Bool = true) -> (frame: CGRect, pixels: CGSize) {
    guard region != nil, nativeScale > 0 else {
      return (CGRect(origin: .zero, size: size), pixels)
    }
    let part = PartFrame.pixels(region, in: pixels, snapped: snapped)
    let frame = CGRect(
      x: part.minX / nativeScale,
      y: part.minY / nativeScale,
      width: part.width / nativeScale,
      height: part.height / nativeScale
    )
    return (frame, CGSize(width: part.width.rounded(), height: part.height.rounded()))
  }

  private static func wholePixels(_ points: CGFloat, nativeScale: CGFloat) -> CGFloat {
    let pixels = points * nativeScale
    return pixels.rounded(.down) / nativeScale
  }
}
