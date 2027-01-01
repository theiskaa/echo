import CoreGraphics
import EchoFront

/// Where a zoom settling cuts the picture as the room it comes to rest in changes, as Echo's keyboard, the keys row or
/// the strip of typed text comes or goes: the foot of what shows goes from where it is to the new room's on the spring
/// the picture settles on, stepped at the same refreshes, so the picture, its card and its cut move as one. A room that
/// changes again on the way is gone to from there, at the speed it has. Pure.
nonisolated struct ZoomCut: Equatable {
  /// The room it goes to, on the stage.
  let room: CGRect
  /// How fast the foot moves now, in points a second; less than zero as it goes up.
  private(set) var speed: CGFloat
  // How far the foot is below the room's now, in points; less than zero for above it.
  private var left: CGFloat
  // The spring's pace, a second.
  private let pace: CGFloat
  // When the refresh it last stepped to shows; nil until the first.
  private var last: Double?

  // Within this of the room's foot, in points, half a pixel on a screen of two, it is at rest: what is left would
  // never show.
  private static let near: CGFloat = 0.25

  /// A cut that starts at the next refresh.
  ///
  /// - Parameters:
  ///   - foot: Where what shows ends now, down the stage.
  ///   - speed: How fast that moves, in points a second.
  ///   - room: The room it goes to, on the stage.
  ///   - response: The response of the spring the picture settles on, in seconds.
  init(from foot: CGFloat, speed: CGFloat, to room: CGRect, response: CGFloat) {
    self.room = room
    self.speed = speed
    left = foot - room.maxY
    pace = CriticalSpring.pace(response: response)
  }

  /// What may show of the picture now, on the stage: the room, down to the foot.
  var frame: CGRect {
    CGRect(x: room.minX, y: room.minY, width: room.width, height: max(.zero, room.height + left))
  }

  /// Whether it is at the room's foot.
  var rests: Bool {
    abs(left) < Self.near
  }

  /// Steps it to the refresh shown at `time`, on the refreshes' clock, in seconds: one no refresh has stepped yet
  /// begins at `before`, the refresh before, and a refresh missed doesn't count, as with the settle.
  ///
  /// - Parameters:
  ///   - time: When the refresh shows.
  ///   - before: When the refresh before it showed.
  mutating func step(at time: Double, after before: Double) {
    (left, speed) = CriticalSpring.step(left, speed: speed, pace: pace, by: time - max(last ?? before, before))
    last = time
  }
}
