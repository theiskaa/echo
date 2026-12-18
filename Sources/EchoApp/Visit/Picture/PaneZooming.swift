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
  /// How long the other Mac takes to answer what it is asked of the display, measured as its first pictures draw.
  var askTime = AskTime()
  /// Whether the pinch under way asks ahead of the fingers' lift (``PinchAsk``).
  private(set) var pinchAsk = PinchAsk()
  // The wait after which the pinch under way counts as paused.
  private var pinchPause: Task<Void, Never>?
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
  /// The display whose view a glide under way moves; nil while none glides.
  var glides: UInt32?
  /// A settle out past the picture showing, held until the picture it asked for shows; nil while none is.
  private(set) var settleHold: SettleHold?
  // The wait after which a held settle starts anyway.
  private var settleCap: Task<Void, Never>?

  /// The middle of the display, as shares of it.
  static let centre = CGPoint(x: 0.5, y: 0.5)

  /// Asks afresh as ``RegionAsk`` says for what shows at `zoom`.
  ///
  /// - Parameters:
  ///   - shown: What shows, as shares of the display; nil at Fit.
  ///   - zoom: The zoom.
  ///   - picture: The pixels all of the display takes at that zoom.
  ///   - moving: Whether the view moves and hasn't come to rest, about to leave what is drawn live (``MoveAsk``).
  /// - Returns: Whether the ask changed.
  @discardableResult
  mutating func ask(shown: CGRect?, zoom: CGFloat, picture: CGSize, moving: Bool = false) -> Bool {
    ask.ask(shown: shown, zoom: shown == nil ? .zero : zoom, picture: picture, moving: moving, leaving: moving)
  }

  /// A pinch begins: it may ask ahead once again.
  mutating func pinchBegins() {
    pinchAsk = PinchAsk()
    pinchPause?.cancel()
    pinchPause = nil
  }

  /// The pinch under way shows `zoom` at `now`, and counts as paused if nothing moves it again before `pause` ends.
  ///
  /// - Parameters:
  ///   - zoom: The zoom it shows.
  ///   - now: When.
  ///   - pause: The wait.
  mutating func pinchMoved(to zoom: CGFloat, at now: Duration, pause: Task<Void, Never>) {
    pinchAsk.moved(to: zoom, at: now)
    pinchPause?.cancel()
    pinchPause = pause
  }

  /// The zoom the pinch under way asks for now, if it asks now (``PinchAsk``).
  ///
  /// - Parameters:
  ///   - picture: The pixels all of the display takes at the zoom shown.
  ///   - now: When.
  ///   - answer: How long the other Mac takes to answer an ask.
  /// - Returns: The zoom; nil for none.
  mutating func pinchAhead(_ picture: CGSize, at now: Duration, answer: Duration) -> CGFloat? {
    pinchAsk.due(at: now, magnified: ask.magnified(picture), answer: answer)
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
  }
}
