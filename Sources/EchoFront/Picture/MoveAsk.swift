import CoreGraphics

/// What the stage asks the Mac for while the view moves and hasn't come to rest: a drag in the map, a pan by fingers,
/// the pointer's push or glide. Each new place only becomes the part wanted, kept apart from the part asked
/// (``RegionAsk``) and from the part the pictures drawn now show, so nothing is asked for a place the view only passes
/// through, as each new part costs the Mac a new picture from a key frame. The view moves over what is drawn meanwhile:
/// the pictures drawn now, live and at their detail, and under them the last picture of the whole display, older and
/// coarser (``Cover``). One part is asked mid-move, and no other until the Mac starts it, where what shows leaves both;
/// and, where the view moves slowly enough that a part asked now still holds it as its picture comes, where more than
/// ``backup`` of what shows will be the whole picture's by the time the Mac could answer, as the live part leaves what
/// shows. A drag across the display moves too fast for that and asks only as it rests. Once the view rests, a finger
/// lifts, a glide ends or the move is cut short, the move ends, and the pane asks for where it rests. Pure.
package struct MoveAsk: Equatable {
  /// What is drawn under what shows.
  package struct Cover: Equatable {
    /// Whether all of what shows has pixels, the pictures drawn now or the whole picture under them, and what must show
    /// live is in the pictures drawn now.
    package var hasPixels: Bool
    /// The part the pictures drawn now show, as shares of the display; nil where none is drawn.
    package var drawn: CGRect?

    /// What is drawn under `shown`.
    ///
    /// - Parameters:
    ///   - shown: What shows, as shares of the display.
    ///   - drawn: The part the pictures drawn now show, as shares of the display; nil where none is drawn yet.
    ///   - whole: Whether a picture of the whole display lies under them.
    ///   - live: What must show in the pictures drawn now, as shares of the display; nil for nothing.
    package init(_ shown: CGRect, drawn: CGRect?, whole: Bool, live: CGRect? = nil) {
      hasPixels = MoveAsk.covers(shown, drawn: drawn, whole: whole, live: live)
      self.drawn = drawn
    }
  }

  /// The share of what shows that may be the whole picture's, older and coarser, before a slow move asks a part: half,
  /// so a pan that reads along asks about once for each part's width it moves, not for each edge it nears.
  package static let backup: CGFloat = 0.5
  // How far what shows may pass the edge of what is drawn, as a share of the display, and still count as covered: the
  // wire's part is rounded to 65,535ths, and the layer to whole pixels.
  private static let slack: CGFloat = 0.001
  // How much of each new speed goes into the speed believed, so one uneven step moves it only halfway.
  private static let smoothing: CGFloat = 0.5

  /// Whether a part asked mid-move waits for the Mac to start it, so no other is asked meanwhile.
  package private(set) var waits = false
  /// How fast what shows moves, across and down, in shares of the display a second; nil until two moves are known.
  package private(set) var speed: CGVector?
  // Where what shows was last, and when.
  private var last: CGPoint?
  private var lastAt = Duration.zero

  /// Creates the rule while nothing moves.
  package init() {}

  /// The view moved and shows `shown` now, not at rest.
  ///
  /// - Parameters:
  ///   - shown: What shows, as shares of the display.
  ///   - cover: What is drawn under it.
  ///   - now: When, on a clock that never jumps.
  ///   - answer: How long the Mac takes to answer an ask (``AskTime``).
  /// - Returns: Whether to ask for it now: where no part asked mid-move waits, and what shows has no pixels somewhere,
  ///   or the view moves slowly and the live part will cover too little of it by the time the Mac could answer.
  package mutating func moved(_ shown: CGRect, cover: Cover, at now: Duration, answer: Duration) -> Bool {
    follow(shown, at: now)
    guard !waits else {
      return false
    }
    guard cover.hasPixels else {
      return true
    }
    guard let speed, slow(shown, speed: speed, answer: answer) else {
      return false
    }
    let seconds = answer / .seconds(1)
    let ahead = shown.offsetBy(dx: speed.dx * seconds, dy: speed.dy * seconds)
    return Self.live(ahead, drawn: cover.drawn) < 1 - Self.backup
  }

  // Learns how fast what shows moves from where it was last.
  private mutating func follow(_ shown: CGRect, at now: Duration) {
    defer {
      last = shown.origin
      lastAt = now
    }
    guard let last, now > lastAt else {
      return
    }
    let seconds = (now - lastAt) / .seconds(1)
    let step = CGVector(dx: (shown.minX - last.x) / seconds, dy: (shown.minY - last.y) / seconds)
    let before = speed ?? step
    speed = CGVector(
      dx: before.dx + (step.dx - before.dx) * Self.smoothing,
      dy: before.dy + (step.dy - before.dy) * Self.smoothing
    )
  }

  // Whether what shows moves slowly enough that a part asked now, reaching a margin and a half ahead, holds it as the
  // Mac's answer comes and for some time after: it moves no more than one margin while the answer comes.
  private func slow(_ shown: CGRect, speed: CGVector, answer: Duration) -> Bool {
    let seconds = answer / .seconds(1)
    let reach = RegionAsk.margin
    return abs(speed.dx) * seconds <= shown.width * reach && abs(speed.dy) * seconds <= shown.height * reach
  }

  /// The share of `shown` that the pictures drawn now show, live and at their detail; the rest is the whole picture's,
  /// older and coarser, or nothing.
  ///
  /// - Parameters:
  ///   - shown: What shows, as shares of the display.
  ///   - drawn: The part the pictures drawn now show, as shares of the display; nil where none is drawn.
  /// - Returns: The share.
  static func live(_ shown: CGRect, drawn: CGRect?) -> CGFloat {
    let area = shown.width * shown.height
    let overlap = drawn.map { shown.intersection($0) } ?? .null
    return area > 0 && !overlap.isNull ? overlap.width * overlap.height / area : 0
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
  package mutating func rests() {
    self = MoveAsk()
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
