import CoreGraphics
import EchoWire

/// Fingers on the picture as the stage keeps them between gestures: how they point; Trackpad mode's pointer, which
/// stays where the Mac's pointer was last sent, by a finger or by a trackpad or mouse alike, so the two never part;
/// and what the Mac trackpad's system swipes left open there, which anything else sent there closes. Where a finger's
/// gesture acts follows from how fingers point, but for a scroll on the picture, which acts under them in Trackpad
/// mode too. A tap in Trackpad mode clicks at once, whatever comes after it: a finger that lands soon after, rests and
/// then moves drags, as a touch and hold does (``OneFinger``). Pure.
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

  /// How fingers point.
  var mode = TouchMode.touch
  /// Trackpad mode's pointer, which a finger moves and the picture's glide puts over another point.
  var cursor = TouchCursor()
  /// The Mac trackpad's system swipes, and what the last left open.
  var swipe = SystemSwipe()
  /// Whether the Mac was told where its pointer is since the session or the display shown last changed, and nothing
  /// sent since went nowhere: until it is, it scrolls nowhere, or where the pointer was before.
  var pointerTold = false
  /// Trackpad mode's pointer as the last scroll began, which goes back there if they weren't to scroll.
  var beforeScroll: TouchCursor?

  /// Where a gesture of fingers that landed at `point` acts, but for a scroll (``scrollPlace(_:holding:in:)``): there
  /// in Touch mode, at the pointer in Trackpad mode.
  ///
  /// - Parameters:
  ///   - point: Where the fingers landed, in the picture's own points.
  ///   - picture: The picture's size.
  /// - Returns: The place.
  func place(_ point: CGPoint, in picture: CGSize) -> Place {
    mode == .touch ? .finger(point) : .pointer(cursor.point(in: picture))
  }

  /// Where a scroll of fingers that landed at `point` acts: there. In Trackpad mode it acts at the pointer instead when
  /// they landed off the picture, as on the pad under it, or while a button is held, as moving the pointer would drag
  /// what it holds.
  ///
  /// - Parameters:
  ///   - point: Where the fingers landed, in the picture's own points; nil off the picture.
  ///   - holding: Whether a button is held.
  ///   - picture: The picture's size.
  /// - Returns: The place.
  func scrollPlace(_ point: CGPoint?, holding: Bool, in picture: CGSize) -> Place {
    if let point, mode == .touch || !holding {
      return .finger(point)
    }
    return .pointer(cursor.point(in: picture))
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
      pointerTold = true
    case .click(let click):
      cursor.put(x: click.x, y: click.y)
      pointerTold = true
    default:
      break
    }
  }

  /// A finger landed: Trackpad mode's pointer takes its speed from rest.
  ///
  /// - Parameter time: When.
  mutating func landed(at time: Duration) {
    cursor.landed(at: time)
  }
}
