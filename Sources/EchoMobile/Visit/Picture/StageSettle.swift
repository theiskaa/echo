import CoreGraphics
import EchoFront

/// A zoom let go, or asked for, on its way to where it comes to rest: its spring, stepped at each refresh, and what
/// goes with it: where it cuts the picture while the room it comes to rest in changes, and what it waits for while the
/// room Echo's keyboard takes is still to come. It begins at the first refresh that steps it, and a refresh missed on
/// its way doesn't count, so no work done meanwhile eats into it: the first keyboard of a launch takes the main thread
/// for about 120 ms right after the first step, in an iPhone 17 Pro's simulator, which was most of the way. Pure.
nonisolated struct StageSettle {
  /// Where it stands at a refresh: the scale of the picture's view as laid out, where that seems scrolled to, and
  /// whether the zoom and the cut are both there.
  typealias Step = (scale: CGFloat, offset: CGPoint, rests: Bool)

  /// Where it comes to rest.
  private(set) var landing: ZoomLanding
  /// Its way there.
  private(set) var motion: ZoomSettle
  /// When that began, on the refreshes' clock, in seconds; nil until a refresh steps it.
  private(set) var began: Double?
  // When the refresh it last stepped to shows; nil until the first.
  private var stepped: Double?
  /// The zoom it goes to.
  let zoom: PictureZoom
  /// What zooms it.
  let mover: ZoomHint.Mover
  /// What it waits for before it asks the Mac for where it rests.
  var waits: ZoomWaits
  /// Where it cuts the picture, while the room it comes to rest in changed under it; nil where that is as it was.
  private(set) var cut: ZoomCut?
  /// Whether it gives back a pinch that was no pinch, which a finger landing finishes rather than keeps halfway.
  let givesBack: Bool
  /// Whether it began with the picture smaller than the glass it fills (``PinchOut``).
  let isSmaller: Bool

  /// A settle that begins at the next refresh.
  ///
  /// - Parameters:
  ///   - landing: Where it comes to rest.
  ///   - zoom: The zoom it goes to.
  ///   - motion: Its way there.
  ///   - mover: What zooms it.
  ///   - waits: What it waits for before it asks the Mac.
  ///   - cut: Where it cuts the picture; nil for a room as it was.
  ///   - givesBack: Whether it gives back a pinch that was none; not unless said.
  ///   - isSmaller: Whether it begins with the picture smaller than the glass it fills; not unless said.
  init(
    to landing: ZoomLanding,
    at zoom: PictureZoom,
    on motion: ZoomSettle,
    by mover: ZoomHint.Mover,
    waits: ZoomWaits = .none,
    cut: ZoomCut? = nil,
    givesBack: Bool = false,
    isSmaller: Bool = false
  ) {
    self.landing = landing
    self.zoom = zoom
    self.motion = motion
    self.mover = mover
    self.waits = waits
    self.cut = cut
    self.givesBack = givesBack
    self.isSmaller = isSmaller
  }

  /// Where it starts from.
  var start: Step {
    with(motion.step(at: .zero))
  }

  /// How fast it moves now, its springs solved once, no further on than it was last stepped; as it starts, for one no
  /// refresh has stepped yet: what a settle sent on from it goes on at.
  ///
  /// - Parameter time: When, on the refreshes' clock, in seconds.
  /// - Returns: How fast its scale grows, as a share of itself a second, and how fast it moves the picture besides,
  ///   across and down, in points a second.
  func velocity(at time: Double) -> (speed: CGFloat, drift: CGPoint) {
    motion.velocity(at: began.map { min(time, stepped ?? time) - $0 } ?? .zero)
  }

  /// Steps it, and its cut, to the refresh shown at `time`: one no refresh has stepped yet begins at `last`.
  ///
  /// - Parameters:
  ///   - time: When the refresh shows, on the refreshes' clock, in seconds.
  ///   - last: When the refresh before it showed.
  /// - Returns: Where it stands then.
  mutating func step(at time: Double, after last: Double) -> Step {
    let start = (began ?? last) + max(.zero, last - (stepped ?? last))
    began = start
    stepped = time
    cut?.step(at: time, after: last)
    return with(motion.step(at: time - start))
  }

  /// It goes on to another place to rest, from where it shows, beginning at the next refresh.
  ///
  /// - Parameters:
  ///   - landing: Where it comes to rest now.
  ///   - motion: Its way there.
  ///   - cut: Where it cuts the picture on it.
  mutating func aim(at landing: ZoomLanding, on motion: ZoomSettle, cut: ZoomCut?) {
    self.landing = landing
    self.motion = motion
    self.cut = cut
    began = nil
    stepped = nil
  }

  // It is there only once its cut is too.
  private func with(_ step: Step) -> Step {
    (step.scale, step.offset, step.rests && cut?.rests != false)
  }
}
