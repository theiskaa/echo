import CoreGraphics
import EchoFront
import EchoUI
import EchoWire

/// Typing into the other Mac on the main window's pane, with the rules iOS types by: at 100% the view keeps the caret
/// in sight while the person types (``CaretFollow``), and stops as they move the view themselves until the next key
/// they type; with Zoom to Type on, the first key typed while controlling at Fit, where the other Mac's text shows
/// under 8 points, goes to 100% about the caret, or the place clicked where the other Mac names no caret
/// (``ClickAim``), else the pointer (``TypingZoom``); giving control back, or turning Zoom to Type off, comes back to
/// Fit, unless the person moved the view meanwhile, and choosing Fit ends it there. A caret of a display other than
/// the one shown, as while another is on its way, is never followed. Pure.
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

  /// How the pane shows the picture now, read afresh each time.
  struct Room: Equatable {
    /// Whether the person chose to control the other Mac.
    var controlling = false
    /// Fit, or 100%.
    var scale = ViewerScale.fit
    /// Fit's size, in this Mac's points for each of the other Mac's points; nil before a display shows.
    var fit: CGFloat?
    /// 100%'s size, in the same points; nil before a display shows.
    var actual: CGFloat?
    /// The display's size in the other Mac's points; nil before one shows.
    var points: CGSize?
    /// Whether Zoom to Type is on.
    var zoomsToType = false
    /// Where this Mac's pointer is over the picture, as shares of the display; nil where it is elsewhere.
    var pointer: CGPoint?
  }

  // The middle of the display, which a zoom to type stands about where nothing else says where.
  private static let centre = CGPoint(x: 0.5, y: 0.5)

  /// The caret, as shares of the display, as the other Mac last told it; nil where the app won't say.
  private(set) var caret: CGRect?
  private var follow = CaretFollow()
  private var aim = ClickAim()
  private var zoom = TypingZoom()
  // Whether a key was typed since control was last taken: the zoom to type comes with the first, as Echo's keyboard
  // coming does on iOS.
  private var typing = false
  // The turn of the focus last heard, which a new one says was newly placed.
  private var turn: UInt8?

  /// Whether the pane wants the other Mac's focus: while the person controls at 100%, or with Zoom to Type on.
  ///
  /// - Parameter room: How the pane shows the picture.
  /// - Returns: Whether it does.
  static func wantsFocus(_ room: Room) -> Bool {
    room.controlling && (room.scale == .actual || room.zoomsToType)
  }

  /// The other Mac's focus came: its caret is followed while the person types, and focus newly placed forgets the
  /// place clicked once typed at.
  ///
  /// - Parameters:
  ///   - focus: The focus.
  ///   - fenced: Whether another display is on its way, so the caret may be of the display before.
  ///   - now: When, on the pane's clock.
  ///   - room: How the pane shows the picture.
  /// - Returns: What to do.
  mutating func heard(_ focus: Focus, fenced: Bool, at now: Duration, in room: Room) -> Step? {
    if turn.map({ $0 != focus.turn }) ?? false {
      aim.focusMoved()
    }
    turn = focus.turn
    guard !fenced else {
      return nil
    }
    caret = focus.placedCaret.map { region in
      CGRect(
        x: Pointer.share(region.x),
        y: Pointer.share(region.y),
        width: Pointer.share(region.width),
        height: Pointer.share(region.height)
      )
    }
    if caret != nil {
      aim.forget()
    }
    return look(at: now, in: room)
  }

  /// The person typed a key on the other Mac: the caret is followed again, the first key since control was taken
  /// zooms to type where it is to, and where the other Mac names no caret, the place clicked just before is kept in
  /// sight.
  ///
  /// - Parameters:
  ///   - now: When, on the pane's clock.
  ///   - room: How the pane shows the picture.
  /// - Returns: What to do.
  mutating func typed(at now: Duration, in room: Room) -> Step? {
    follow.typed(at: now)
    aim.typed(at: now)
    if !typing, room.controlling {
      typing = true
      if room.zoomsToType, let fit = room.fit, let actual = room.actual {
        zoom = zoom.before == nil ? TypingZoom(zoom: actual) : zoom
        let shown = room.scale == .fit ? StageZoom.fit : StageZoom(actual, fit: fit)
        if zoom.keyboardCame(over: shown, middle: nil, fit: fit) != nil {
          let about = TypingZoom.anchor(caret: caret, click: aim.place, pointer: room.pointer ?? Self.centre)
          return .zoom(about: about)
        }
      }
    }
    return caret == nil ? look(at: now, in: room) : nil
  }

  /// The person clicked the other Mac's picture.
  ///
  /// - Parameters:
  ///   - place: Where, as shares of the display.
  ///   - now: When, on the pane's clock.
  mutating func clicked(_ place: CGPoint, at now: Duration) {
    aim.clicked(place, at: now)
  }

  /// The person moved the view themselves: the caret isn't followed until they type, and a zoom to type no longer
  /// comes back to Fit.
  ///
  /// - Parameter room: How the pane shows the picture.
  mutating func handMoved(in room: Room) {
    follow.handMoved()
    zoom.personMoved(to: nil, fit: room.fit ?? .zero, typing: typing)
  }

  /// The person chose Fit or 100%: Fit ends a zoom to type there.
  ///
  /// - Parameters:
  ///   - scale: What they chose.
  ///   - room: How the pane showed the picture before.
  mutating func chose(_ scale: ViewerScale, in room: Room) {
    guard let fit = room.fit, let actual = room.actual else {
      return
    }
    zoom.personMoved(to: scale == .fit ? fit : actual, fit: fit, typing: typing)
  }

  /// Control was given back: a zoom to type comes back to Fit, unless the person moved the view meanwhile, and the next
  /// time control is taken, the first key zooms again.
  ///
  /// - Returns: What to do.
  mutating func controlEnded() -> Step? {
    typing = false
    aim.forget()
    return zoom.keyboardWent(byPerson: true) == nil ? nil : .fit
  }

  /// Zoom to Type was turned off: a zoom to type that holds comes back to Fit, unless the person moved the view
  /// meanwhile.
  ///
  /// - Returns: What to do.
  mutating func zoomToTypeOff() -> Step? {
    zoom.keyboardWent(byPerson: true) == nil ? nil : .fit
  }

  /// Another display shows: its caret and the place clicked are of the display before.
  mutating func displayChanged() {
    caret = nil
    aim.forget()
  }

  /// What to keep in sight now: the caret the other Mac told, else the box about the place clicked once typing
  /// started soon after it, while the person controls at 100% and types without their hand pausing it.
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
