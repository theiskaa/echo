import CoreGraphics

/// The zoom to type: as Echo's keyboard comes over the Mac's picture, the picture zooms in so the text typed into
/// shows as large as the person likes to type at (``readable(caret:zoom:)``): the Mac's 13-point text at 100% the
/// first time, and afterwards at the zoom the person last pinched to while typing, one for the device; never out, and
/// not at all where that is hardly larger than it shows. It stays while focus moves between fields and buttons, which
/// takes the keyboard away and brings it back, and ends as the person pinches back to Fit, hides the keyboard, takes
/// Watch or leaves; hidden or given back, the zoom and the middle from before come back, unless the person zoomed or
/// panned meanwhile. While the picture stands at a window the person chose, the keyboard zooms nothing: only what shows
/// comes back as it goes, after the caret was followed. A Mac viewer zooms by the same rule as a key is typed at Fit,
/// from its Actual Size as 100%. Pure.
package struct TypingZoom: Equatable {
  /// How tall the caret is in the Mac's 13-point text, in its points: the line height macOS lays 13-point system text
  /// at, measured, which a zoom of 1 shows 16 screen points tall.
  package static let lineCaret: CGFloat = 16
  /// The shortest and tallest caret, as shares of ``lineCaret``, taken for a line of text the zoom reads by: from
  /// 6.5-point text to 52-point; past either, as a selection told for a caret, the zoom to type is as for 13-point
  /// text.
  package static let caretRange: ClosedRange<CGFloat> = 0.5...4
  /// The least the zoom to type magnifies: a fifth or more, so the keyboard never brings a zoom too small to be worth
  /// the move; where the text shows nearly as large already, nothing moves.
  package static let least: CGFloat = 1.2

  /// The zoom it zooms to, in screen points for each of the Mac's points.
  package private(set) var zoom: CGFloat
  /// The zoom and the middle of what showed before it zoomed, while it holds; nil while none does.
  package private(set) var before: (zoom: PictureZoom, middle: CGPoint?)?
  /// Whether the person zoomed or panned since it zoomed, so nothing comes back as it ends.
  package private(set) var moved = false
  // Whether what holds is a window's zoom, which says nothing of how large the person likes to type.
  private var isWindows = false

  /// The zoom to type, zooming to `zoom`.
  ///
  /// - Parameter zoom: The zoom it zooms to; 100% unless said.
  package init(zoom: CGFloat = 1) {
    self.zoom = zoom
  }

  package static func == (lhs: Self, rhs: Self) -> Bool {
    lhs.zoom == rhs.zoom && lhs.before?.zoom == rhs.before?.zoom && lhs.before?.middle == rhs.before?.middle
      && lhs.moved == rhs.moved
  }

  /// Echo's keyboard came over the picture: the zoom to take, if no zoom to type holds yet and the text typed into
  /// would show at least ``least`` times larger at its readable zoom (``readable(caret:zoom:)``), which it never
  /// zooms past the most.
  ///
  /// - Parameters:
  ///   - shown: The zoom shown.
  ///   - middle: The middle of what shows, as shares of the display; nil for the picture's top left.
  ///   - fit: The room's Fit.
  ///   - caret: How tall the caret is, in the Mac's points; nil where the app won't say.
  /// - Returns: The zoom; nil for none.
  package mutating func keyboardCame(
    over shown: PictureZoom,
    middle: CGPoint?,
    fit: CGFloat,
    caret: CGFloat?
  ) -> PictureZoom? {
    let wanted = min(Self.readable(caret: caret, zoom: zoom), PictureZoom.top(fit: fit))
    guard before == nil, wanted >= shown.value(fit: fit) * Self.least else {
      return nil
    }
    let target = PictureZoom(wanted, fit: fit)
    guard target != shown else {
      return nil
    }
    before = (shown, middle)
    moved = false
    isWindows = false
    return target
  }

  /// The picture went to a window the person chose, at `shown`: a zoom to type that held ends with nothing to come back
  /// to from before it, and with Echo's keyboard up, the window's is what comes back as it goes.
  ///
  /// - Parameters:
  ///   - shown: The zoom the window shows at.
  ///   - middle: The middle of what shows there, as shares of the display; nil at Fit.
  ///   - typing: Whether Echo's keyboard is up.
  package mutating func wentToWindow(_ shown: PictureZoom, middle: CGPoint?, typing: Bool) {
    before = typing ? (shown, middle) : nil
    moved = false
    isWindows = true
  }

  /// The zoom that shows a caret `caret` points tall as tall as the Mac's 13-point text shows at `zoom`, the zoom to
  /// type: larger for smaller text, smaller for larger; `zoom` itself for a caret unknown or outside ``caretRange``.
  ///
  /// - Parameters:
  ///   - caret: How tall the caret is, in the Mac's points; nil where the app won't say.
  ///   - zoom: The zoom to type.
  /// - Returns: The zoom.
  package static func readable(caret: CGFloat?, zoom: CGFloat) -> CGFloat {
    guard let caret, caretRange.contains(caret / lineCaret) else {
      return zoom
    }
    return zoom * lineCaret / caret
  }

  /// How tall the caret is in the Mac's points, which the zoom to type reads the text's size by.
  ///
  /// - Parameters:
  ///   - caret: The caret, as shares of the display; nil where the app won't say.
  ///   - points: The display's size in the Mac's points; nil where it isn't known.
  /// - Returns: The height; nil where either is unknown.
  package static func caretHeight(_ caret: CGRect?, on points: CGSize?) -> CGFloat? {
    guard let caret, let points else {
      return nil
    }
    return caret.height * points.height
  }

  /// The person zoomed to `shown` or panned while it holds: nothing comes back as it ends, and a zoom past Fit while
  /// the keyboard is up is the zoom to type from now on, kept as the zoom that shows the Mac's 13-point text as large
  /// as they chose to see the text they type into, but from a window's zoom, which teaches none; back at Fit, it ends.
  ///
  /// - Parameters:
  ///   - shown: The zoom they came to; nil for a pan.
  ///   - fit: The room's Fit.
  ///   - typing: Whether Echo's keyboard is up.
  ///   - caret: How tall the caret is, in the Mac's points; nil where the app won't say.
  package mutating func personMoved(to shown: CGFloat?, fit: CGFloat, typing: Bool, caret: CGFloat? = nil) {
    guard before != nil else {
      return
    }
    personMoved(atFit: shown.map { $0 <= fit } ?? false)
    guard let shown, shown > fit, typing, !isWindows else {
      return
    }
    zoom = shown / Self.readable(caret: caret, zoom: 1)
  }

  /// The person moved the view themselves while it holds, panning or choosing a zoom, which teaches no zoom to type:
  /// nothing comes back as it ends, and one they brought back to Fit ends it.
  ///
  /// - Parameter atFit: Whether they came to Fit.
  package mutating func personMoved(atFit: Bool = false) {
    guard before != nil else {
      return
    }
    moved = true
    if atFit {
      before = nil
    }
  }

  /// The keyboard went: by the person, or as they took Watch or left, the zoom ends and what to come back to is
  /// given, unless they zoomed or panned meanwhile; by focus leaving a field, it holds.
  ///
  /// - Parameter byPerson: Whether the person put it away.
  /// - Returns: The zoom and middle to come back to; nil for none.
  package mutating func keyboardWent(byPerson: Bool) -> (zoom: PictureZoom, middle: CGPoint?)? {
    guard byPerson, let before else {
      return nil
    }
    self.before = nil
    return moved ? nil : before
  }

  /// How long the zoom to type waits into its settle, at most, for the room Echo's keyboard takes before it asks the
  /// Mac for what will show, in seconds: the keyboard tells its room a refresh or two after it is asked for, and one
  /// that never does, as with a hardware keyboard, still has its picture asked for long before the settle rests.
  package static let roomWait: Double = 0.15

  /// Whether the room Echo's keyboard takes at the foot of the picture's room is still to change: coming up with none
  /// of the room taken yet and not floating, or gone with room still taken. A zoom to type asks the Mac for what will
  /// show only once it has, so it never asks for a room about to change.
  ///
  /// - Parameters:
  ///   - keyboardUp: Whether Echo's keyboard is up over the picture, as last seen.
  ///   - keyboard: How far up the room's foot Echo's keyboard reaches, as the window last measured it.
  ///   - floating: Whether Echo's keyboard floats over the window, which takes none of the room.
  /// - Returns: Whether it is.
  package static func roomComing(keyboardUp: Bool, keyboard: CGFloat, floating: Bool) -> Bool {
    let taken = keyboard > .zero || floating
    return keyboardUp != taken
  }

  /// What the zoom to type zooms about, as shares of the display: the caret; else the place the person last clicked;
  /// else the pointer.
  ///
  /// - Parameters:
  ///   - caret: The caret, as shares of the display, where the app says.
  ///   - click: Where the person last clicked.
  ///   - pointer: Where the Mac's pointer is.
  /// - Returns: The point.
  package static func anchor(caret: CGRect?, click: CGPoint?, pointer: CGPoint) -> CGPoint {
    caret.map { CGPoint(x: $0.midX, y: $0.midY) } ?? click ?? pointer
  }
}
