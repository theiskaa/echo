import CoreGraphics
import EchoWire

/// The Mac's one pointer as the stage moves it, from a trackpad, a mouse or fingers, as the wire's messages: where it
/// is as a fraction of the picture, from its top left as UIKit's coordinates are, its far edges the display's, with
/// the buttons held; each press counted as a Mac counts clicks (``ClickCount``), with the reach of the input that made
/// it; scrolls in their gesture's phases, and the coast after a lift (``ScrollCoast``), which a new scroll ends first.
/// A move outside the picture isn't the Mac's, but a drag may leave it, and a press outside it never goes. Pure, so
/// the stage's pointer is tested without UIKit.
nonisolated struct StagePointer {
  private var buttons = PointerButtons()
  private var clicks = ClickCount()
  private var momentum = ScrollCoast()
  // Where the row of clicks being counted began, with a tap or a press: a counted tap clicks there.
  private var rowStart = CGPoint.zero

  /// The row of clicks being counted, and where it began: put back as it was after a tap that clicked nothing.
  var row: (clicks: ClickCount, start: CGPoint) {
    get { (clicks, rowStart) }
    set { (clicks, rowStart) = newValue }
  }

  /// Whether a button is held.
  var holds: Bool {
    !buttons.isEmpty
  }

  /// Whether this button is held, and no other.
  ///
  /// - Parameter button: The button's number for the wire.
  /// - Returns: Whether it alone is held.
  func holdsOnly(_ button: UInt8) -> Bool {
    buttons == PointerButtons(button: button)
  }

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
    return (Pointer.position(point.x / picture.width), Pointer.position(point.y / picture.height))
  }

  /// Where something let go on the picture lands on the Mac's display, as a press there would.
  ///
  /// - Parameters:
  ///   - point: Where it was let go, in the picture's own points.
  ///   - picture: The picture's size.
  /// - Returns: Across and down, 0 to 65,535; nil outside the picture.
  static func place(_ point: CGPoint, in picture: CGSize) -> (x: UInt16, y: UInt16)? {
    contains(point, picture) ? position(point, in: picture) : nil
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
  ///   - reach: How far from the last press one may be and still count with it: a pointer's, or a finger's for a hold.
  /// - Returns: The messages, in order; none for a press outside the picture.
  mutating func press(
    _ button: UInt8,
    at point: CGPoint,
    in picture: CGSize,
    time: Duration,
    reach: CGFloat = ClickCount.pointerReach
  ) -> [InputMessage] {
    guard Self.contains(point, picture) else {
      return []
    }
    let count = clicks.press(button, at: point, time: time, reach: reach)
    if count == 1 {
      rowStart = point
    }
    let (x, y) = Self.position(point, in: picture)
    let down = goesDown(button, count: count, x: x, y: y)
    buttons.insert(PointerButtons(button: button))
    return down
  }

  /// A button came up, wherever the pointer is: its release goes if its press went, so the Mac never gets an up whose
  /// down it never had, as from a press outside the picture.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire.
  ///   - point: Where the pointer is, in the picture's own points.
  ///   - picture: The picture's size.
  /// - Returns: The release; nil for a button not held.
  mutating func release(_ button: UInt8, at point: CGPoint, in picture: CGSize) -> InputMessage? {
    guard buttons.remove(PointerButtons(button: button)) != nil else {
      return nil
    }
    let (x, y) = Self.position(point, in: picture)
    return Click(button: button, down: false, count: clicks.release(button), x: x, y: y)
      .map(InputMessage.click)
  }

  /// A tap of fingers on the glass, or of one in Trackpad mode at its pointer: the pointer moves to where it clicks,
  /// then the button goes down and up, counted with the input's reach. A counted tap clicks where the first click of
  /// its row did, a tap's or a press's, not where it landed, so a finger's double tap selects the word it began on;
  /// nothing waits to see whether another tap follows.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire.
  ///   - point: Where it landed, in the picture's own points.
  ///   - picture: The picture's size.
  ///   - time: When it landed.
  ///   - reach: How far from the last tap one may land and still count with it.
  /// - Returns: The messages, in order; none for a tap outside the picture.
  mutating func tap(
    _ button: UInt8,
    at point: CGPoint,
    in picture: CGSize,
    time: Duration,
    reach: CGFloat
  ) -> [InputMessage] {
    guard Self.contains(point, picture) else {
      return []
    }
    let count = clicks.press(button, at: point, time: time, reach: reach)
    if count == 1 {
      rowStart = point
    }
    let (x, y) = Self.position(rowStart, in: picture)
    let up = Click(button: button, down: false, count: count, x: x, y: y)
      .map(InputMessage.click)
    return goesDown(button, count: count, x: x, y: y) + [up].compactMap(\.self)
  }

  // The pointer goes there with the buttons held now, then the button goes down there, counted.
  private func goesDown(_ button: UInt8, count: UInt8, x: UInt16, y: UInt16) -> [InputMessage] {
    let move = Pointer(x: x, y: y, buttons: buttons)
      .map(InputMessage.pointer)
    let down = Click(button: button, down: true, count: count, x: x, y: y)
      .map(InputMessage.click)
    return [move, down].compactMap(\.self)
  }

  /// The next press counts one, however soon and near: Trackpad mode's drag armed by a tap goes down as a single click,
  /// not as the tap's second, which a Mac would drag as a double click.
  mutating func startOver() {
    clicks.reset()
  }

  /// A trackpad's two fingers scrolled. As they begin, a coast under way ends first, as fingers touching a Mac's
  /// trackpad end it, then the pointer goes to where they scroll (``scrollBegins(at:in:)``).
  ///
  /// - Parameters:
  ///   - translation: The movement since the last, in points.
  ///   - phase: Where the gesture is.
  ///   - point: Where the pointer is, in the picture's own points.
  ///   - picture: The picture's size.
  /// - Returns: The messages, in order.
  mutating func scroll(_ translation: CGPoint, phase: ScrollPhase, at point: CGPoint, in picture: CGSize)
    -> [InputMessage]
  {
    let lead = phase == .began ? scrollBegins(at: point, in: picture) : []
    let scrolls = momentum.scroll(ScrollMapping.trackpad(translation, phase: phase))
      .map(InputMessage.scroll)
    return lead + scrolls
  }

  /// Two fingers on the glass scrolled: as far on the Mac as they moved over the picture, so what is under them stays
  /// under them, at Fit and at 100% alike; a coast under way ends first.
  ///
  /// - Parameters:
  ///   - translation: The movement since the last, in the stage's points.
  ///   - picture: The picture's size on the stage, in points.
  ///   - display: The shown display's size in the Mac's points.
  ///   - phase: Where the gesture is.
  /// - Returns: The scrolls, in order; none while the picture has no size.
  mutating func touchScroll(
    _ translation: CGPoint,
    picture: CGSize,
    display: CGSize,
    phase: ScrollPhase
  ) -> [InputMessage] {
    guard let scroll = ScrollMapping.touch(translation, picture: picture, display: display, phase: phase) else {
      return []
    }
    return momentum.scroll(scroll)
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

  /// A trackpad's or wheel's scroll begins: a coast under way ends where it went, then the pointer goes to where the
  /// scroll is, as the Mac scrolls what is under its pointer, which no hover may have told it yet, as after control
  /// began or the display changed.
  ///
  /// - Parameters:
  ///   - point: Where the pointer is, in the picture's own points.
  ///   - picture: The picture's size.
  /// - Returns: The messages, in order; no move outside the picture.
  mutating func scrollBegins(at point: CGPoint, in picture: CGSize) -> [InputMessage] {
    let ends = momentum.end()
      .map(InputMessage.scroll)
    return [ends, move(to: point, in: picture)].compactMap(\.self)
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

  /// Two fingers lifted from the glass at `velocity`: whether the coast begins, at the speed they had over the picture
  /// as the Mac's points, which the stage's refreshes then step.
  ///
  /// - Parameters:
  ///   - velocity: Their speed, in the stage's points a second.
  ///   - picture: The picture's size on the stage, in points.
  ///   - display: The shown display's size in the Mac's points.
  ///   - now: When, on the refreshes' clock.
  /// - Returns: Whether it coasts.
  mutating func touchLift(_ velocity: CGPoint, picture: CGSize, display: CGSize, at now: Duration) -> Bool {
    momentum.lift(ScrollMapping.onMac(velocity, picture: picture, display: display) ?? .zero, at: now)
  }

  /// A finger touched the glass while coasting: the coast ends, as a finger on a Mac's trackpad ends it.
  ///
  /// - Returns: The scroll that ends it; none if it hadn't begun.
  mutating func endCoast() -> InputMessage? {
    momentum.end()
      .map(InputMessage.scroll)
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

  /// Whether a point is on the picture. The far edges count: a pointer pushed to them is at the display's own edge,
  /// where the Mac shows its hidden Dock.
  ///
  /// - Parameters:
  ///   - point: The point, in the picture's own points.
  ///   - picture: The picture's size.
  /// - Returns: Whether it is.
  static func contains(_ point: CGPoint, _ picture: CGSize) -> Bool {
    picture.width > 0 && picture.height > 0 && point.x >= 0 && point.y >= 0 && point.x <= picture.width
      && point.y <= picture.height
  }
}
