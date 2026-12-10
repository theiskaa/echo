import CoreGraphics
import EchoWire

/// A trackpad's or mouse's pointer on the picture as the wire's messages: where it is as a fraction of the picture,
/// from its top left as UIKit's coordinates are, with the buttons held; each press counted as a Mac counts clicks
/// (``ClickCount``); scrolls in their gesture's phases, and the coast after a lift (``MomentumRule``), which a new
/// scroll ends first. A move outside the picture isn't the Mac's, but a drag may leave it, and a press outside it
/// never goes. Pure, so the stage's pointer is tested without UIKit.
nonisolated struct StagePointer {
  private var buttons = PointerButtons()
  private var clicks = ClickCount()
  private var momentum = MomentumRule()

  /// Whether the coast after a lift goes on: the stage's refreshes step it.
  var isCoasting: Bool {
    momentum.isCoasting
  }

  /// A point on the picture as a fraction of it, from the top left, kept inside it.
  ///
  /// - Parameters:
  ///   - point: The point, in the picture's own points from its top left.
  ///   - picture: The picture's size, in points.
  /// - Returns: Across and down, 0 to 65,535.
  static func position(_ point: CGPoint, in picture: CGSize) -> (x: UInt16, y: UInt16) {
    guard picture.width > 0, picture.height > 0 else {
      return (0, 0)
    }
    let x = min(max(point.x / picture.width, 0), 1) * Pointer.scale
    let y = min(max(point.y / picture.height, 0), 1) * Pointer.scale
    return (UInt16(x.rounded()), UInt16(y.rounded()))
  }

  /// The pointer moved, hovering or dragging.
  ///
  /// - Parameters:
  ///   - point: Where it is, in the picture's own points.
  ///   - picture: The picture's size.
  /// - Returns: The move; nil outside the picture with no button held.
  func move(to point: CGPoint, in picture: CGSize) -> InputMessage? {
    guard Self.contains(point, picture) || !buttons.isEmpty else {
      return nil
    }
    let (x, y) = Self.position(point, in: picture)
    return Pointer(x: x, y: y, buttons: buttons)
      .map(InputMessage.pointer)
  }

  /// A button went down: the pointer moves there first, so the click lands where it shows, then the click goes with
  /// its count.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire: 0 primary, 1 secondary, 2 the middle.
  ///   - point: Where the pointer is, in the picture's own points.
  ///   - picture: The picture's size.
  ///   - time: When it went down.
  /// - Returns: The messages, in order; none for a press outside the picture.
  mutating func press(_ button: UInt8, at point: CGPoint, in picture: CGSize, time: Duration) -> [InputMessage] {
    guard Self.contains(point, picture) else {
      return []
    }
    let count = clicks.press(button, at: point, time: time, reach: ClickCount.pointerReach)
    let (x, y) = Self.position(point, in: picture)
    let move = Pointer(x: x, y: y, buttons: buttons)
      .map(InputMessage.pointer)
    buttons.insert(Self.held(button))
    let click = Click(button: button, down: true, count: count, x: x, y: y)
      .map(InputMessage.click)
    return [move, click].compactMap(\.self)
  }

  /// A button came up, wherever the pointer is: its release always goes, as its press may have.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire.
  ///   - point: Where the pointer is, in the picture's own points.
  ///   - picture: The picture's size.
  /// - Returns: The release.
  mutating func release(_ button: UInt8, at point: CGPoint, in picture: CGSize) -> InputMessage? {
    buttons.remove(Self.held(button))
    let (x, y) = Self.position(point, in: picture)
    return Click(button: button, down: false, count: clicks.release(button), x: x, y: y)
      .map(InputMessage.click)
  }

  /// A trackpad's two fingers scrolled: a coast under way ends first, as fingers touching a Mac's trackpad end it.
  ///
  /// - Parameters:
  ///   - translation: The movement since the last, in points.
  ///   - phase: Where the gesture is.
  /// - Returns: The scrolls, in order.
  mutating func scroll(_ translation: CGPoint, phase: ScrollPhase) -> [InputMessage] {
    momentum.scroll(ScrollMapping.trackpad(translation, phase: phase))
      .map(InputMessage.scroll)
  }

  /// A mouse wheel stepped: a coast under way ends first.
  ///
  /// - Parameters:
  ///   - translation: The movement, in points.
  ///   - pointsPerNotch: The points UIKit gives one notch, if known.
  /// - Returns: The scrolls, in order.
  mutating func wheel(_ translation: CGPoint, pointsPerNotch: CGFloat?) -> [InputMessage] {
    momentum.scroll(ScrollMapping.wheel(translation, pointsPerNotch: pointsPerNotch))
      .map(InputMessage.scroll)
  }

  /// The fingers lifted at `velocity`: whether the coast begins, which the stage's refreshes then step.
  ///
  /// - Parameters:
  ///   - velocity: Their speed, in points a second.
  ///   - now: When, on the refreshes' clock.
  /// - Returns: Whether it coasts.
  mutating func lift(_ velocity: CGPoint, at now: Duration) -> Bool {
    momentum.lift(velocity, at: now)
  }

  /// A refresh while coasting: the coast's step due, if one is.
  ///
  /// - Parameter now: When, on the refreshes' clock.
  /// - Returns: The scroll.
  mutating func coast(at now: Duration) -> InputMessage? {
    momentum.step(at: now)
      .map(InputMessage.scroll)
  }

  /// Everything was let go on the Mac: no button is held, the coast stops, and the next click counts one.
  mutating func letGo() {
    buttons = []
    clicks.reset()
    momentum.stop()
  }

  private static func contains(_ point: CGPoint, _ picture: CGSize) -> Bool {
    CGRect(origin: .zero, size: picture)
      .contains(point)
  }

  // The buttons a wire button holds down: the middle and any other as the middle.
  private static func held(_ button: UInt8) -> PointerButtons {
    switch button {
    case Click.primary: .left
    case Click.primary + 1: .right
    default: .other
    }
  }
}
