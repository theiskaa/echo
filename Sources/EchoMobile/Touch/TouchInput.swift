import CoreGraphics
import EchoWire

/// Fingers on the picture as the stage keeps them between gestures: how they point; Trackpad mode's pointer, which
/// stays where the Mac's pointer was last sent, by a finger or by a trackpad or mouse alike, so the two never part;
/// whether a tap armed a drag for a finger landing soon after; and what the Mac trackpad's system swipes left open
/// there, which anything else sent there closes. Where a finger's gesture acts follows from how fingers point. Pure.
nonisolated struct TouchInput {
  /// Where a finger's gesture acts.
  enum Place: Equatable {
    /// Where the finger is, as in Touch mode.
    case finger(CGPoint)
    /// Where Trackpad mode's pointer is.
    case pointer(CGPoint)

    /// The point, in the picture's own points.
    var point: CGPoint {
      switch self {
      case .finger(let point), .pointer(let point): point
      }
    }
  }

  /// Trackpad mode's drag after a tap.
  enum Drag: Equatable {
    /// None.
    case none
    /// A tap armed one for a finger landing soon after.
    case armed
    /// The finger drags, its button down.
    case dragging
  }

  /// How fingers point.
  var mode = TouchMode.touch
  /// Trackpad mode's pointer, which a finger moves and the picture's glide puts over another point.
  var cursor = TouchCursor()
  /// Trackpad mode's drag after a tap.
  private var drag = Drag.none
  /// The Mac trackpad's system swipes, and what the last left open.
  var swipe = SystemSwipe()

  /// Where a gesture of fingers that landed at `point` acts: there in Touch mode, at the pointer in Trackpad mode.
  ///
  /// - Parameters:
  ///   - point: Where the fingers landed, in the picture's own points.
  ///   - picture: The picture's size.
  /// - Returns: The place.
  func place(_ point: CGPoint, in picture: CGSize) -> Place {
    mode == .touch ? .finger(point) : .pointer(cursor.point(in: picture))
  }

  /// How far from the last press one may be and still count with it: a finger's reach in Touch mode, a pointer's in
  /// Trackpad mode.
  var reach: CGFloat {
    mode == .touch ? ClickCount.fingerReach : ClickCount.pointerReach
  }

  /// A message went to the Mac: Trackpad mode's pointer stays where the Mac's was sent, and the system swipes forget
  /// what they left open unless it was theirs.
  mutating func noted(_ message: InputMessage) {
    swipe.sent(message)
    switch message {
    case .pointer(let moved):
      cursor.put(x: moved.x, y: moved.y)
    case .click(let click):
      cursor.put(x: click.x, y: click.y)
    default:
      break
    }
  }

  /// Fingers tapped: in Trackpad mode one finger's tap arms a drag for a finger landing soon after; two fingers' tap,
  /// a right click, arms none.
  ///
  /// - Parameters:
  ///   - button: The tap's button.
  ///   - time: When.
  mutating func tapped(_ button: UInt8, at time: Duration) {
    if mode == .trackpad, button == Click.primary {
      cursor.tapped(at: time)
    }
  }

  /// Something but a finger on the picture came between, as a touch on the zoom's controls or control changing: the
  /// tap before it arms no drag, and a drag it armed is disarmed. A drag under way goes on, so its button still comes
  /// up as it ends.
  mutating func forgetTap() {
    cursor.forgetTap()
    if drag == .armed {
      drag = .none
    }
  }

  /// Whether a finger drags in Trackpad mode, its button down.
  var drags: Bool {
    drag == .dragging
  }

  /// A finger landed: in Trackpad mode it drags if it lands soon after a tap. One that joins a drag under way leaves
  /// it dragging, so the drag's button still comes up as the drag ends.
  ///
  /// - Parameter time: When.
  mutating func landed(at time: Duration) {
    let soon = cursor.lands(at: time)
    guard drag != .dragging else {
      return
    }
    drag = mode == .trackpad && soon ? .armed : .none
  }

  /// One finger began to move Trackpad mode's pointer: whether it drags, as a tap armed it.
  ///
  /// - Returns: Whether its button goes down.
  mutating func pointerPanBegan() -> Bool {
    guard drag == .armed else {
      drag = .none
      return false
    }
    drag = .dragging
    return true
  }

  /// The finger moving Trackpad mode's pointer lifted: whether a drag ends with it.
  ///
  /// - Returns: Whether its button comes up.
  mutating func pointerPanEnded() -> Bool {
    defer { drag = .none }
    return drag == .dragging
  }
}
