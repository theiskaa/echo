import CoreGraphics
import EchoFront
import EchoUI
import EchoWire

/// Typing into the other Mac on the main window's pane, with the rules iOS types by: at 100% the view keeps the caret
/// in sight while the person types (``CaretFollow``), and stops as they move the view themselves or scroll the other
/// Mac until the next key they type; with Zoom to Type on, a key typed while controlling at Fit, where the other Mac's
/// text shows under 8 points, goes to 100% about the caret, or the place clicked where the other Mac names no caret
/// (``ClickAim``), else the pointer (``TypingZoom``). Giving control back, turning Zoom to Type off, another display or
/// the picture going comes back to Fit, unless the person moved the view meanwhile or chose 100% themselves; choosing
/// Fit ends it there, and no key zooms again until control is taken again. A caret of a display other than the one
/// shown, as while another is on its way, is never followed. Pure.
nonisolated struct PaneTyping {
  /// What the pane is to do.
  enum Step: Equatable {
    /// Show 100%, standing about the place, as shares of the display.
    case zoom(about: CGPoint)
    /// Show Fit again.
    case fit
    /// Move what shows the least that keeps this box in sight, as shares of the display.
    case keep(CGRect)
  }

  /// How the pane shows the picture now, as cheap to read as each key typed needs it.
  struct Room: Equatable {
    /// Whether the person's input goes to the other Mac now: while they chose to control it, with the window key, the
    /// picture uncovered and this Mac at its screen.
    var controlling = false
    /// Fit, or 100%.
    var scale = ViewerScale.fit
    /// Whether Zoom to Type is on.
    var zoomsToType = false
    /// The display's size in the other Mac's points; nil before one shows.
    var points: CGSize?
  }

  /// The sizes of Fit and 100%, in this Mac's points for each of the other Mac's points, which follow this Mac's screen
  /// and the other's: measured only as a zoom to type is weighed.
  struct Sizes: Equatable {
    /// Fit's size.
    var fit: CGFloat
    /// 100%'s size.
    var actual: CGFloat
  }

  // The middle of the display, which a zoom to type stands about where nothing else says where.
  private static let centre = CGPoint(x: 0.5, y: 0.5)

  /// The caret, as shares of the display, as the other Mac last told it; nil where the app won't say, or once the
  /// person pressed elsewhere since.
  private(set) var caret: CGRect?
  private var follow = CaretFollow()
  private var aim = ClickAim()
  private var zoom = TypingZoom()
  // Whether the person chose Fit themselves since control was taken: no key zooms to type again until it is taken
  // again.
  private var dismissed = false
  // The turn of the focus last heard, which a new one says was newly placed.
  private var turn: UInt8?
  // The caret forgotten as the person pressed elsewhere, and its turn: the same told again is a report from before the
  // press, and is let be.
  private var forgotten: (caret: CGRect, turn: UInt8?)?

  /// Whether a zoom to type holds, which the pane comes back from.
  var zoomHolds: Bool {
    zoom.before != nil
  }

  /// Whether the pane wants the other Mac's focus: while the person's input goes there at 100%, or with Zoom to Type
  /// on.
  ///
  /// - Parameter room: How the pane shows the picture.
  /// - Returns: Whether it does.
  static func wantsFocus(_ room: Room) -> Bool {
    room.controlling && (room.scale == .actual || room.zoomsToType)
  }

  /// The other Mac's focus came, of the display shown: its caret is followed while the person types, and focus newly
  /// placed forgets the place clicked once typed at.
  ///
  /// - Parameters:
  ///   - focus: The focus.
  ///   - now: When, on the pane's clock.
  ///   - room: How the pane shows the picture.
  /// - Returns: What to do.
  mutating func heard(_ focus: Focus, at now: Duration, in room: Room) -> Step? {
    if turn.map({ $0 != focus.turn }) ?? false {
      aim.focusMoved()
    }
    turn = focus.turn
    let told = focus.placedCaret.map { region in
      CGRect(
        x: Pointer.share(region.x),
        y: Pointer.share(region.y),
        width: Pointer.share(region.width),
        height: Pointer.share(region.height)
      )
    }
    if let forgotten, forgotten.caret == told, forgotten.turn == focus.turn {
      return nil
    }
    forgotten = nil
    caret = told
    if caret != nil {
      aim.forget()
    }
    return look(at: now, in: room)
  }

  /// The person typed a key on the other Mac: the caret is followed again, from where it is known now, a key at Fit
  /// zooms to type where the text is too small to read, and where the other Mac names no caret, the place clicked just
  /// before is kept in sight. While another display is on its way, what it shows isn't known yet, so nothing moves.
  ///
  /// - Parameters:
  ///   - now: When, on the pane's clock.
  ///   - room: How the pane shows the picture.
  ///   - fenced: Whether another display is on its way.
  ///   - sizes: Measures Fit and 100%; nil before a display shows.
  ///   - pointer: Reads where this Mac's pointer is over the picture, as shares of the display; nil elsewhere.
  /// - Returns: What to do.
  mutating func typed(
    at now: Duration,
    in room: Room,
    fenced: Bool = false,
    sizes: () -> Sizes?,
    pointer: () -> CGPoint?
  ) -> Step? {
    follow.typed(at: now)
    aim.typed(at: now)
    guard room.controlling, !fenced else {
      return nil
    }
    if room.zoomsToType, room.scale == .fit, !dismissed, !zoomHolds, let sizes = sizes() {
      var next = TypingZoom(zoom: sizes.actual)
      if next.keyboardCame(over: .fit, middle: nil, fit: sizes.fit) != nil {
        zoom = next
        // The pointer is read only where nothing nearer says where the zoom stands.
        let pointed = caret == nil && aim.place == nil ? pointer() : nil
        let about = TypingZoom.anchor(caret: caret, click: aim.place, pointer: pointed ?? Self.centre)
        return .zoom(about: about)
      }
    }
    return look(at: now, in: room)
  }

  /// The person pressed the primary button on the picture, as it went to the other Mac: the caret told before is of
  /// where focus was, and is forgotten.
  ///
  /// - Parameters:
  ///   - place: Where, as shares of the display.
  ///   - now: When, on the pane's clock.
  mutating func clicked(_ place: CGPoint, at now: Duration) {
    aim.clicked(place, at: now)
    if let caret {
      forgotten = (caret, turn)
    }
    caret = nil
  }

  /// The person moved what shows themselves: the caret isn't followed until they type, and a zoom to type no longer
  /// comes back to Fit.
  mutating func handMoved() {
    follow.handMoved()
    zoom.personMoved(to: nil, fit: .zero, typing: true)
  }

  /// The person scrolled the other Mac: the caret isn't followed until they type, so the view stays as they look about
  /// there; what shows here didn't move, so a zoom to type still comes back to Fit.
  mutating func scrolledThere() {
    follow.handMoved()
  }

  /// The person chose Fit or 100%: Fit ends a zoom to type there and none comes again until control is taken again;
  /// 100% keeps it as theirs.
  ///
  /// - Parameters:
  ///   - scale: What they chose.
  ///   - sizes: The sizes of Fit and 100%; nil before a display shows.
  mutating func chose(_ scale: ViewerScale, sizes: Sizes?) {
    if scale == .fit {
      dismissed = true
    }
    guard let sizes else {
      return
    }
    zoom.personMoved(to: scale == .fit ? sizes.fit : sizes.actual, fit: sizes.fit, typing: true)
  }

  /// Control was taken: a key at Fit may zoom to type again, whatever the person chose before.
  mutating func controlTaken() {
    dismissed = false
  }

  /// Control was given back: a zoom to type comes back to Fit, unless the person moved the view meanwhile, and nothing
  /// of the typing before is kept, so taking control again starts afresh.
  ///
  /// - Returns: What to do.
  mutating func controlEnded() -> Step? {
    let back = zoom.keyboardWent(byPerson: true)
    self = PaneTyping()
    return back == nil ? nil : .fit
  }

  /// Zoom to Type was turned off: a zoom to type that holds comes back to Fit, unless the person moved the view
  /// meanwhile.
  ///
  /// - Returns: What to do.
  mutating func zoomToTypeOff() -> Step? {
    zoom.keyboardWent(byPerson: true) == nil ? nil : .fit
  }

  /// Another display shows, or the picture goes: a zoom to type comes back to Fit, unless the person moved the view
  /// meanwhile or chose 100%, and the caret, the place clicked and the focus's turn are of the display before.
  ///
  /// - Returns: Fit, where it comes back to it.
  mutating func displayChanged() -> ViewerScale? {
    caret = nil
    forgotten = nil
    turn = nil
    aim.forget()
    return zoom.keyboardWent(byPerson: true) == nil ? nil : .fit
  }

  /// The other Mac's focus is no longer asked for: the caret it told is forgotten, as a newer one won't come.
  mutating func focusStopped() {
    caret = nil
    forgotten = nil
    turn = nil
  }

  /// What to keep in sight now: the caret the other Mac told, else the box about the place clicked once typing
  /// started soon after it, while the person's input goes to the other Mac at 100% and they type without their hand
  /// pausing it.
  ///
  /// - Parameters:
  ///   - now: When, on the pane's clock.
  ///   - room: How the pane shows the picture.
  /// - Returns: What to do.
  func look(at now: Duration, in room: Room) -> Step? {
    guard room.controlling, room.scale == .actual, follow.follows(at: now, keyboardUp: false),
      let box = caret ?? aim.box(on: room.points)
    else {
      return nil
    }
    return .keep(box)
  }
}
