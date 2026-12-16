import CoreGraphics
import EchoFront
import EchoWire

/// What the pane keeps of the picture's zoom: the zoom it rests at, the size it is laid out at past Fit, which a pinch
/// or a settle moves through, the pinch or settle under way, what the other Mac is asked for of the display and while
/// the view moves, when the zoom hint shows, and the part each generation of the picture showed. Each visit starts it
/// afresh.
nonisolated struct PaneZooming {
  /// The zoom it rests at, in this Mac's pixels for each of the other Mac's.
  var zoom = StageZoom.fit
  /// The size the picture is laid out at past Fit; nil while it is laid out at Fit.
  var laidOut: CGFloat?
  /// A pinch or a settle under way.
  var phase = ZoomPhase.idle
  /// The pinch under way, as the trackpad's steps tell it.
  var pinch: PinchReading?
  /// What the other Mac is asked for of the display.
  var ask = RegionAsk()
  /// What it is asked for while the view moves and hasn't come to rest.
  var moving = MoveAsk()
  /// When the zoom hint shows.
  var hint = ZoomHint()
  /// The part of the display each recent generation of the picture showed, by its generation and display.
  var parts: [(generation: UInt32, display: UInt32, region: Region?)] = []
  /// Counts each generation placed, each display and each visit, so a wait for one acts only while it is the latest.
  var placings = 0
  /// Where the zoom stood as the visit was last told.
  var told: ZoomStanding?
  /// What the scroll view showed of the picture as last laid out, in points.
  var room = CGSize.zero
  /// The zoom a settle under way scales from, which its steps' scales are of.
  var settlesFrom: CGFloat = 1
  /// The zoom a settle under way comes to rest at.
  var settlesTo = StageZoom.fit

  /// How many generations' parts are kept.
  static let partsKept = 4
  /// The middle of the display, as shares of it.
  static let centre = CGPoint(x: 0.5, y: 0.5)

  /// A generation started, showing `region` of `display`: kept, the oldest let go.
  ///
  /// - Parameters:
  ///   - generation: The generation.
  ///   - display: Its display.
  ///   - region: The part it shows; nil for all of the display.
  mutating func started(_ generation: UInt32, display: UInt32, region: Region?) {
    parts.append((generation, display, region))
    parts.removeFirst(max(.zero, parts.count - Self.partsKept))
  }

  /// The part a generation of `display` showed, if it is kept.
  ///
  /// - Parameters:
  ///   - generation: The generation.
  ///   - display: Its display.
  /// - Returns: The part, nil inside for all of the display; nil where it isn't kept.
  func part(of generation: UInt32, display: UInt32) -> Region?? {
    parts.last { $0.generation == generation && $0.display == display }
      .map(\.region)
  }
}
