import CoreGraphics
import EchoWire

/// What the stage asks the shared Mac for, so a zoomed picture comes sharp, at the screen's own pixels, for only the
/// part it shows: at Fit, all of the display at the picture's pixels; zoomed, what shows with a margin of ``margin`` of
/// its size on each side, so small pans need nothing new, or all of the display where that part would cover
/// ``whole`` of it or more. A new part is asked only as what shows comes within a quarter of the margin of the
/// part's edge, or the zoom has moved more than ``drift`` from the one the part was asked at. While the view is
/// pushed or glides one way, the part reaches twice the margin ahead and half behind, so a steady push asks less
/// often. Each new part costs the Mac a new picture from a coarse start, which the margin keeps rare. Pure.
package struct RegionAsk: Equatable {
  /// The margin round what shows, as a share of its size on each side. A starting value.
  package static let margin: CGFloat = 0.15
  /// How much of the display a part covers, as a share of its area, from which all of it is asked. A starting value.
  package static let whole: CGFloat = 0.8
  /// How far the zoom moves from the one a part was asked at, as a share of it, before the part is asked afresh at
  /// the new zoom's pixels. A starting value.
  package static let drift: CGFloat = 0.15
  // How near the part's edge, as a share of the margin, what shows comes before the part is asked afresh.
  private static let nearing: CGFloat = 0.25
  // The margin ahead of a view pushed one way, and behind it, as shares of the margin.
  private static let ahead: CGFloat = 2
  private static let behind: CGFloat = 0.5

  /// The part asked, as shares of the display; nil for all of it.
  package private(set) var part: CGRect?
  /// The pixels asked for it.
  package private(set) var pixels = CGSize.zero
  // The zoom the part was asked at; nil at Fit, or before anything was asked.
  private var zoom: CGFloat?

  /// Creates the rule before anything was asked.
  package init() {}

  // The rule having asked `part` at `pixels` and `zoom`.
  private init(part: CGRect?, pixels: CGSize, zoom: CGFloat?) {
    self.part = part
    self.pixels = pixels
    self.zoom = zoom
  }

  /// The part as the wire carries it; nil for all of the display.
  package var region: Region? {
    part.flatMap { part in
      let x = Pointer.position(part.minX)
      let y = Pointer.position(part.minY)
      return Region(
        x: x,
        y: y,
        width: min(Pointer.position(part.width), UInt16.max - x),
        height: min(Pointer.position(part.height), UInt16.max - y)
      )
    }
  }

  /// Asks afresh as the stage stands now, where its rules say.
  ///
  /// - Parameters:
  ///   - shown: What shows, as shares of the display; nil at Fit.
  ///   - zoom: The zoom's size, in screen points for each of the Mac's points.
  ///   - picture: The pixels the whole picture takes at that zoom, as the Mac is asked for all of its display.
  ///   - heading: Which way the view is pushed or glides, across and down, by sign; none for none.
  /// - Returns: Whether the ask changed.
  @discardableResult
  package mutating func ask(
    shown: CGRect?,
    zoom: CGFloat,
    picture: CGSize,
    heading: CGPoint = .zero
  ) -> Bool {
    guard let shown else {
      return set(nil, pixels: picture, zoom: nil)
    }
    let margin = (x: shown.width * Self.margin, y: shown.height * Self.margin)
    let left = margin.x * Self.reach(heading.x < 0, heading.x > 0)
    let right = margin.x * Self.reach(heading.x > 0, heading.x < 0)
    let top = margin.y * Self.reach(heading.y < 0, heading.y > 0)
    let bottom = margin.y * Self.reach(heading.y > 0, heading.y < 0)
    let wanted = CGRect(
      x: shown.minX - left,
      y: shown.minY - top,
      width: shown.width + left + right,
      height: shown.height + top + bottom
    )
    .intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
    let part = wanted.width * wanted.height >= Self.whole ? nil : wanted
    guard due(shown, margin: margin, zoom: zoom) else {
      return false
    }
    let pixels = part.map { part in
      CGSize(width: round(picture.width * part.width), height: round(picture.height * part.height))
    }
    return set(part, pixels: pixels ?? picture, zoom: zoom)
  }

  // How far a side's margin reaches, as a share of the margin: farther ahead, less behind.
  private static func reach(_ isAhead: Bool, _ isBehind: Bool) -> CGFloat {
    isAhead ? ahead : isBehind ? behind : 1
  }

  /// Forgets the part asked, as for another display: the next ask goes whatever it is, and until then all of the
  /// display is asked at the pixels last asked.
  package mutating func forget() {
    self = RegionAsk(part: nil, pixels: pixels, zoom: nil)
  }

  // Whether a new part is due: none was asked at this zoom's kind, the zoom moved past the drift, or what shows nears
  // an edge of the part asked that isn't the display's own.
  private func due(_ shown: CGRect, margin: (x: CGFloat, y: CGFloat), zoom: CGFloat) -> Bool {
    guard let asked = self.zoom, abs(zoom / asked - 1) <= Self.drift else {
      return true
    }
    guard let part else {
      return false
    }
    let reach = (x: margin.x * Self.nearing, y: margin.y * Self.nearing)
    let near = [
      part.minX > 0 && shown.minX - part.minX < reach.x,
      part.maxX < 1 && part.maxX - shown.maxX < reach.x,
      part.minY > 0 && shown.minY - part.minY < reach.y,
      part.maxY < 1 && part.maxY - shown.maxY < reach.y,
    ]
    return near.contains(true)
  }

  private mutating func set(_ part: CGRect?, pixels: CGSize, zoom: CGFloat?) -> Bool {
    let next = RegionAsk(part: part, pixels: pixels, zoom: zoom)
    defer { self = next }
    return next != self
  }
}
