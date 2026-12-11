import CoreGraphics

/// The picture's edges as a finger reaches them, on the part of the picture nothing covers: the keys row, the strip and
/// the keyboard below it, the bar above. A band runs just inside each of that part's edges: at Fit, where the picture
/// stands above the keys row, the bottom one runs along the picture's own bottom edge, and at 100%, or under a
/// keyboard, it sits on the top of what covers the picture's foot. A one-finger swipe that lands in a band and moves in
/// from it sends the Mac's pointer to that edge of its display, at the finger's place along it, so the Mac shows its
/// hidden Dock or menu bar; that point is also the place the picture lifts clear of a keyboard. Two fingers landing
/// near the right edge are the Mac's Notification Center swipe. Pure.
nonisolated struct EdgeReach {
  /// How far in from an edge a swipe may land and still reach it, in points: a fingertip's edge on glass that has none
  /// to feel in a window. Unmeasured.
  private static let band: CGFloat = 16
  /// How far in from the right edge the middle of two fingers may land for Notification Center, in points: the least a
  /// touch target takes, as two fingertips can't both land in ``band``. Unmeasured.
  private static let sideReach: CGFloat = 44

  /// The picture's frame, in the stage's points.
  let picture: CGRect
  /// The part of it nothing covers, in the stage's points.
  let uncovered: CGRect
  // Whether the picture is zoomed past Fit, when a band acts only where the picture's own edge lies within it.
  private let zoomed: Bool

  /// The edges of a picture as they stand.
  ///
  /// - Parameters:
  ///   - picture: The picture's frame, in the stage's points; at 100% it may reach past the stage.
  ///   - shown: The part of the stage nothing covers, in the same points.
  ///   - zoomed: Whether the picture is zoomed past Fit, where a band acts only along the picture's own edge.
  init(picture: CGRect, shown: CGRect, zoomed: Bool = false) {
    self.picture = picture
    uncovered = picture.intersection(shown)
    self.zoomed = zoomed
  }

  /// Where the Mac's pointer goes for a one-finger swipe: the display's edge on each side whose band the finger landed
  /// in, both in a corner, at the finger's place along it, once the swipe moves in from one of them.
  ///
  /// - Parameters:
  ///   - landing: Where the finger landed, in the stage's points.
  ///   - moving: Which way it moves, as its first travel or speed.
  /// - Returns: The point on the picture, in its own points from its top left; nil for a swipe that landed outside
  ///   every band, or moves along or out of the ones it landed in.
  func reach(from landing: CGPoint, moving: CGPoint) -> CGPoint? {
    guard uncovered.contains(landing) else {
      return nil
    }
    // Zoomed, a band acts only where the picture's own edge lies within it, so a swipe in from elsewhere pans.
    let left = landing.x < uncovered.minX + Self.band && shows(picture.minX - uncovered.minX, within: Self.band)
    let right = landing.x > uncovered.maxX - Self.band && shows(uncovered.maxX - picture.maxX, within: Self.band)
    let top = landing.y < uncovered.minY + Self.band && shows(picture.minY - uncovered.minY, within: Self.band)
    let bottom = landing.y > uncovered.maxY - Self.band && shows(uncovered.maxY - picture.maxY, within: Self.band)
    let inward = (left && moving.x > 0) || (right && moving.x < 0) || (top && moving.y > 0) || (bottom && moving.y < 0)
    guard inward else {
      return nil
    }
    let along = CGPoint(
      x: min(max(landing.x - picture.minX, 0), picture.width),
      y: min(max(landing.y - picture.minY, 0), picture.height)
    )
    return CGPoint(
      x: left ? 0 : right ? picture.width : along.x,
      y: top ? 0 : bottom ? picture.height : along.y
    )
  }

  /// Whether two fingers whose landings' middle is here start the Mac's Notification Center swipe, rather than a
  /// scroll: near the right edge of the part nothing covers.
  ///
  /// - Parameter middle: The middle of where they landed, in the stage's points.
  /// - Returns: Whether they do.
  func isNotificationCenter(_ middle: CGPoint) -> Bool {
    uncovered.contains(middle) && middle.x >= uncovered.maxX - Self.sideReach
      && shows(uncovered.maxX - picture.maxX, within: Self.sideReach)
  }

  // Whether the picture's own edge, this far inside what shows, lies within a reach of it: always at Fit.
  private func shows(_ inside: CGFloat, within reach: CGFloat) -> Bool {
    !zoomed || inside > -reach
  }
}
