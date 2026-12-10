import CoreGraphics

/// Trackpad mode's pointer. One finger moves it by its travel on the glass, farther when the finger is fast
/// (``PointerAcceleration``), and it stops at the display's edges, where pushing on holds it so the Mac shows its
/// hidden Dock and menu bar. It is kept as a share of the display, so the same travel moves it as far on the glass at
/// Fit and at 100%. A finger that lands soon after a tap's lift drags, as on a Mac's trackpad with tap to click. Pure.
nonisolated struct TouchCursor {
  // Where it starts, as a share of the display: its middle.
  private static let middle = CGPoint(x: 0.5, y: 0.5)

  /// Where it is, as a share of the display across and down, 0 to 1 from the top left.
  private(set) var place = Self.middle
  private var tapLifted: Duration?

  /// Where it is on the picture.
  ///
  /// - Parameter picture: The picture's size, in points.
  /// - Returns: The point, in the picture's own points from its top left.
  func point(in picture: CGSize) -> CGPoint {
    CGPoint(x: place.x * picture.width, y: place.y * picture.height)
  }

  /// Puts it at a point of the picture, as where Touch mode's last touch left the Mac's pointer.
  ///
  /// - Parameters:
  ///   - point: The point, in the picture's own points.
  ///   - picture: The picture's size, in points.
  mutating func put(at point: CGPoint, in picture: CGSize) {
    guard picture.width > 0, picture.height > 0 else {
      return
    }
    put(share: CGPoint(x: point.x / picture.width, y: point.y / picture.height))
  }

  /// Puts it at a place of the display, as where the Mac's pointer was last sent.
  ///
  /// - Parameter share: The place, as a share of the display across and down from its top left.
  mutating func put(share: CGPoint) {
    place = Self.kept(share)
  }

  /// The finger moved: the pointer moves by its travel, sped up as the finger is fast, and stays on the display.
  ///
  /// - Parameters:
  ///   - travel: The finger's travel since the last move, in points on the glass.
  ///   - speed: The finger's speed, in points a second.
  ///   - picture: The picture's size on the glass, in points.
  /// - Returns: Where the pointer is now on the picture.
  mutating func move(by travel: CGPoint, speed: CGFloat, in picture: CGSize) -> CGPoint {
    if picture.width > 0, picture.height > 0 {
      let gain = PointerAcceleration.gain(speed: speed)
      let moved = CGPoint(
        x: place.x + travel.x * gain / picture.width,
        y: place.y + travel.y * gain / picture.height
      )
      place = Self.kept(moved)
    }
    return point(in: picture)
  }

  /// A tap lifted: a finger that lands within a double click's interval drags.
  ///
  /// - Parameter time: When it lifted.
  mutating func tapped(at time: Duration) {
    tapLifted = time
  }

  /// A finger landed: whether it drags, landing soon after a tap's lift. A tap arms one landing only.
  ///
  /// - Parameter time: When it landed.
  /// - Returns: Whether it drags.
  mutating func lands(at time: Duration) -> Bool {
    defer { tapLifted = nil }
    return tapLifted.map { time - $0 <= ClickCount.interval } ?? false
  }

  private static func kept(_ place: CGPoint) -> CGPoint {
    CGPoint(x: min(max(place.x, 0), 1), y: min(max(place.y, 0), 1))
  }
}
