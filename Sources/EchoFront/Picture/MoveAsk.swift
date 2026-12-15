import CoreGraphics

/// What the stage asks the Mac for while the view moves and hasn't come to rest: a drag in the map, a pan by fingers,
/// the pointer's push or glide. Each new place only becomes the part wanted, kept apart from the part asked
/// (``RegionAsk``) and from the part the pictures drawn now show, so nothing is asked for a place the view only passes
/// through, as each new part costs the Mac a new picture from a key frame. The view moves over what is drawn meanwhile:
/// the pictures drawn now, and under them the last picture of the whole display. Where what shows leaves both, one part
/// is asked mid-move, and no other until the Mac starts it. Once the view rests, a finger lifts, a glide ends or the
/// move is cut short, the latest part wanted is asked. Pure.
package struct MoveAsk: Equatable {
  /// A part the view wants of the display, as ``RegionAsk/ask(shown:zoom:picture:heading:)`` takes it.
  package struct Want: Equatable {
    /// What shows, as shares of the display.
    package var shown: CGRect
    /// The zoom's size, in screen points for each of the Mac's points.
    package var zoom: CGFloat
    /// The pixels the whole picture takes at that zoom.
    package var picture: CGSize
    /// Which way the view moves, across and down, by sign; none for none.
    package var heading = CGPoint.zero

    /// Creates the part wanted.
    ///
    /// - Parameters:
    ///   - shown: What shows, as shares of the display.
    ///   - zoom: The zoom's size, in screen points for each of the Mac's points.
    ///   - picture: The pixels the whole picture takes at that zoom.
    ///   - heading: Which way the view moves, across and down, by sign; none for none.
    package init(shown: CGRect, zoom: CGFloat, picture: CGSize, heading: CGPoint = .zero) {
      self.shown = shown
      self.zoom = zoom
      self.picture = picture
      self.heading = heading
    }
  }

  // How far what shows may pass the edge of what is drawn, as a share of the display, and still count as covered: the
  // wire's part is rounded to 65,535ths, and the layer to whole pixels.
  private static let slack: CGFloat = 0.001

  /// The part the view last wanted while it moves; nil while nothing moves.
  package private(set) var wanted: Want?
  /// Whether a part asked mid-move waits for the Mac to start it, so no other is asked meanwhile.
  package private(set) var waits = false

  /// Creates the rule while nothing moves.
  package init() {}

  /// The view moved and shows `want` now, not at rest: it is the part wanted from now on.
  ///
  /// - Parameters:
  ///   - want: The part.
  ///   - covered: Whether what is drawn covers what shows (``covers(_:drawn:whole:)``).
  /// - Returns: Whether to ask for it now: only where what shows isn't covered and no part asked mid-move waits.
  package mutating func moved(_ want: Want, covered: Bool) -> Bool {
    wanted = want
    return !covered && !waits
  }

  /// A part was asked mid-move: no other is asked until the Mac starts it.
  package mutating func asked() {
    waits = true
  }

  /// The Mac started a new picture: a part may be asked mid-move again, where what shows leaves it.
  package mutating func started() {
    waits = false
  }

  /// The view rests, is let go to rest somewhere, or its move is cut short: the move ends.
  ///
  /// - Parameter want: The part it rests at, or will; nil for the part last wanted.
  /// - Returns: The part to ask; nil where nothing moved and none is given.
  @discardableResult
  package mutating func rests(at want: Want? = nil) -> Want? {
    defer { self = MoveAsk() }
    return want ?? wanted
  }

  /// Whether what is drawn covers what shows: the last picture of the whole display covers all of it, and otherwise
  /// the part the pictures drawn now show must hold it. What must show live, as the caret the person types at, must be
  /// in that part whatever lies under it, as the whole picture under it shows nothing typed since.
  ///
  /// - Parameters:
  ///   - shown: What shows, as shares of the display.
  ///   - drawn: The part the pictures drawn now show, as shares of the display; nil where none is drawn yet.
  ///   - whole: Whether a picture of the whole display lies under them.
  ///   - live: What must show in the pictures drawn now, as shares of the display; nil for nothing.
  /// - Returns: Whether it covers it.
  package static func covers(_ shown: CGRect, drawn: CGRect?, whole: Bool, live: CGRect? = nil) -> Bool {
    let held = drawn?.insetBy(dx: -slack, dy: -slack)
    guard let held else {
      return false
    }
    return (whole || held.contains(shown)) && live.map { held.contains($0) } ?? true
  }
}
