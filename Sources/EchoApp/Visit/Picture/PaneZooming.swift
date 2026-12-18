import CoreGraphics
import EchoFront
import EchoWire

/// What the pane keeps of the picture's zoom: the zoom it rests at, the size it is laid out at past Fit, which a pinch
/// or a settle moves through, the pinch or settle under way, what the other Mac is asked for of the display and while
/// the view moves, and when the zoom hint shows. Each visit starts it afresh.
nonisolated struct PaneZooming {
  /// The zoom it rests at, in this Mac's pixels for each of the other Mac's.
  var zoom = PictureZoom.fit
  /// The size the picture is laid out at past Fit; nil while it is laid out at Fit.
  var laidOut: CGFloat?
  /// A pinch or a settle under way.
  var phase = ZoomPhase.idle
  /// The pinch under way, as the trackpad's steps tell it.
  var pinch: PinchReading?
  /// What the other Mac is asked for of the display.
  private(set) var ask = RegionAsk()
  /// What it is asked for while the view moves and hasn't come to rest.
  var moving = MoveAsk()
  /// Whether the person moves the view, scrolling it or dragging in the map, so what is asked waits for it to rest but
  /// where what shows leaves what is drawn.
  var handMoves = false
  /// When the zoom hint shows.
  var hint = ZoomHint()
  /// Where the zoom stood as the visit was last told.
  var told: ZoomStanding?
  /// What the scroll view showed of the picture as last laid out, in points.
  var room = CGSize.zero
  /// The zoom a settle under way scales from, which its steps' scales are of.
  var settlesFrom: CGFloat = 1
  /// The zoom a settle under way comes to rest at.
  var settlesTo = PictureZoom.fit
  /// Whether the settle under way is Fit or 100% chosen, counted as it was chosen, or a zoom to type the pane chose:
  /// coming to rest, it is no new choice of the person's.
  var settleChosen = false
  /// The display whose view a glide under way moves; nil while none glides.
  var glides: UInt32?
  /// A settle out past the picture showing, held until the picture it asked for shows; nil while none is.
  private(set) var settleHold: SettleHold?
  // The wait after which a held settle starts anyway.
  private var settleCap: Task<Void, Never>?
  // The zoom the part asked was asked at; nil at Fit, or before anything was asked.
  private var askedAt: CGFloat?

  /// The middle of the display, as shares of it.
  static let centre = CGPoint(x: 0.5, y: 0.5)

  /// Asks afresh as ``RegionAsk`` says for what shows at `zoom`, and always as the zoom comes to 100% from another,
  /// whose pixels the rule's drift would otherwise keep below the other Mac's own.
  ///
  /// - Parameters:
  ///   - shown: What shows, as shares of the display; nil at Fit.
  ///   - zoom: The zoom.
  ///   - picture: The pixels all of the display takes at that zoom.
  /// - Returns: Whether the ask changed.
  @discardableResult
  mutating func ask(shown: CGRect?, zoom: CGFloat, picture: CGSize) -> Bool {
    if shown != nil, zoom == 1, askedAt != 1 {
      ask.forget()
    }
    askedAt = shown == nil ? nil : zoom
    return ask.ask(shown: shown, zoom: shown == nil ? .zero : zoom, picture: picture)
  }

  /// Holds the settle under way, until `cap` starts it anyway.
  ///
  /// - Parameters:
  ///   - hold: The hold.
  ///   - cap: The wait after which the settle starts anyway.
  mutating func hold(_ hold: SettleHold, cap: Task<Void, Never>) {
    dropHold()
    settleHold = hold
    settleCap = cap
  }

  /// A generation was placed: a held settle learns which may answer it.
  ///
  /// - Parameter started: The generation.
  mutating func placed(_ started: StreamStarted) {
    settleHold?.placed(started)
  }

  /// Lets a held settle go, and its wait with it.
  mutating func dropHold() {
    settleHold = nil
    settleCap?.cancel()
    settleCap = nil
  }

  /// Forgets what was asked, as for another display: the next ask goes whatever it is.
  mutating func forgetAsk() {
    ask.forget()
    askedAt = nil
  }
}
