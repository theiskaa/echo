import CoreGraphics
import EchoFront

/// A zoom let go, or asked for, on its way to where it comes to rest: its spring, stepped at each refresh, and what
/// goes with it: where it cuts the picture while the room it comes to rest in changes, and what it waits for while the
/// room Echo's keyboard takes is still to come. It begins at the first refresh that steps it, so the work done as it is
/// asked for never eats into its way. Pure.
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
  init(
    to landing: ZoomLanding,
    at zoom: PictureZoom,
    on motion: ZoomSettle,
    by mover: ZoomHint.Mover,
    waits: ZoomWaits = .none,
    cut: ZoomCut? = nil,
    givesBack: Bool = false
  ) {
    self.landing = landing
    self.zoom = zoom
    self.motion = motion
    self.mover = mover
    self.waits = waits
    self.cut = cut
    self.givesBack = givesBack
  }

  /// Where it starts from.
  var start: Step {
    with(motion.step(at: .zero))
  }

  /// How fast it moves now, its springs solved once; as it starts, for one no refresh has stepped yet: what a settle
  /// sent on from it goes on at.
  ///
  /// - Parameter time: When, on the refreshes' clock, in seconds.
  /// - Returns: How fast its scale grows, as a share of itself a second, and how fast it moves the picture besides,
  ///   across and down, in points a second.
  func velocity(at time: Double) -> (speed: CGFloat, drift: CGPoint) {
    motion.velocity(at: began.map { time - $0 } ?? .zero)
  }

  /// Steps it, and its cut, to the refresh shown at `time`: one no refresh has stepped yet begins at `last`.
  ///
  /// - Parameters:
  ///   - time: When the refresh shows, on the refreshes' clock, in seconds.
  ///   - last: When the refresh before it showed.
  /// - Returns: Where it stands then.
  mutating func step(at time: Double, after last: Double) -> Step {
    let start = began ?? last
    began = start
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
  }

  // It is there only once its cut is too.
  private func with(_ step: Step) -> Step {
    (step.scale, step.offset, step.rests && cut?.rests != false)
  }
}
