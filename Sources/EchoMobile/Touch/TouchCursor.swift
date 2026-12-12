import CoreGraphics
import EchoWire

/// Trackpad mode's pointer. One finger moves it by its travel on the glass, as far across the Mac's display for a swipe
/// across its room whatever the picture's size or zoom, farther when the finger is fast (``PointerAcceleration``), by
/// its speed smoothed (``PointerSpeed``), and it stops at the display's edges, where pushing on holds it so the Mac
/// shows its hidden Dock and menu bar. It is kept as a finer share of the display than the wire's steps, so a slow
/// finger's moves too small for a step add up. A finger that lands soon after a tap's lift drags, as on a Mac's
/// trackpad with tap to click. Pure.
nonisolated struct TouchCursor {
  // Where it starts, as a share of the display: its middle.
  private static let middle = CGPoint(x: 0.5, y: 0.5)

  /// Where it is, as a share of the display across and down, 0 to 1 from the top left.
  private(set) var place = Self.middle
  private var tapLifted: Duration?
  private var pace = PointerSpeed()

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

  // Puts it at a place of the display, as a share of it across and down from its top left.
  private mutating func put(share: CGPoint) {
    place = Self.kept(share)
  }

  /// Puts it where the Mac's pointer was sent, as the wire writes a place: where that is the place it has, to the
  /// wire's step, it keeps its own finer one, so what a slow finger moved short of a step isn't lost.
  ///
  /// - Parameters:
  ///   - x: The place across, as the wire writes it.
  ///   - y: The place down, as the wire writes it.
  mutating func put(x: UInt16, y: UInt16) {
    guard Pointer.position(place.x) != x || Pointer.position(place.y) != y else {
      return
    }
    put(share: CGPoint(x: Pointer.share(x), y: Pointer.share(y)))
  }

  /// The finger moved: the pointer moves by its travel, sped up as the finger is fast, and stays on the display.
  ///
  /// - Parameters:
  ///   - finger: The finger's step, with its speed as the pan says it.
  ///   - picture: The picture's size on the glass, in points.
  /// - Returns: Where the pointer is now on the picture.
  mutating func move(_ finger: FingerMove, in picture: CGSize) -> CGPoint {
    var smoothed = finger
    smoothed.speed = pace.read(finger.speed, at: finger.time)
    let moved = PointerAcceleration.travel(smoothed)
    let display = finger.display
    if display.width > 0, display.height > 0 {
      place = Self.kept(CGPoint(x: place.x + moved.x / display.width, y: place.y + moved.y / display.height))
    }
    return point(in: picture)
  }

  /// A tap lifted: a finger that lands within a double click's interval drags.
  ///
  /// - Parameter time: When it lifted.
  mutating func tapped(at time: Duration) {
    tapLifted = time
  }

  /// Something but a finger on the picture came between, as a touch on the zoom's controls or control changing: the
  /// tap before it arms no drag.
  mutating func forgetTap() {
    tapLifted = nil
  }

  /// A finger landed: whether it drags, landing soon after a tap's lift. A tap arms one landing only. Its speed starts
  /// from rest.
  ///
  /// - Parameter time: When it landed.
  /// - Returns: Whether it drags.
  mutating func lands(at time: Duration) -> Bool {
    pace.landed(at: time)
    defer { tapLifted = nil }
    return tapLifted.map { time - $0 <= ClickCount.interval } ?? false
  }

  private static func kept(_ place: CGPoint) -> CGPoint {
    CGPoint(x: min(max(place.x, 0), 1), y: min(max(place.y, 0), 1))
  }
}
