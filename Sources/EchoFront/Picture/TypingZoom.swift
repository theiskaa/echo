import CoreGraphics

/// The zoom to type: as Echo's keyboard comes over the Mac's picture while its text is too small to read, under 8
/// points, which is under ``textLine`` screen points for each of the Mac's points, the picture zooms in, to 100% the
/// first time and afterwards to the zoom the person last pinched to while typing, one for the device. It stays while
/// focus moves between fields and buttons, which takes the keyboard away and brings it back, and ends as the person
/// pinches back to Fit, hides the keyboard, takes Watch or leaves; hidden or given back, the zoom and the middle from
/// before come back, unless the person zoomed or panned meanwhile. Pure.
package struct TypingZoom: Equatable {
  /// The zoom under which the Mac's text is too small to type into: its 13-point text under 8 points.
  package static let textLine: CGFloat = 0.6

  /// The zoom it zooms to, in screen points for each of the Mac's points.
  package private(set) var zoom: CGFloat
  /// The zoom and the middle of what showed before it zoomed, while it holds; nil while none does.
  package private(set) var before: (zoom: PictureZoom, middle: CGPoint?)?
  /// Whether the person zoomed or panned since it zoomed, so nothing comes back as it ends.
  package private(set) var moved = false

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

  /// Echo's keyboard came over the picture: the zoom to take, if the text is too small and no zoom to type holds yet.
  ///
  /// - Parameters:
  ///   - shown: The zoom shown.
  ///   - middle: The middle of what shows, as shares of the display; nil for the picture's top left.
  ///   - fit: The room's Fit.
  /// - Returns: The zoom; nil for none.
  package mutating func keyboardCame(over shown: PictureZoom, middle: CGPoint?, fit: CGFloat) -> PictureZoom? {
    guard before == nil, shown.value(fit: fit) < Self.textLine else {
      return nil
    }
    let target = PictureZoom(zoom, fit: fit)
    guard target != shown else {
      return nil
    }
    before = (shown, middle)
    moved = false
    return target
  }

  /// The person zoomed to `shown` or panned while it holds: nothing comes back as it ends, and a zoom past Fit while
  /// the keyboard is up is the zoom to type from now on; back at Fit, it ends.
  ///
  /// - Parameters:
  ///   - shown: The zoom they came to; nil for a pan.
  ///   - fit: The room's Fit.
  ///   - typing: Whether Echo's keyboard is up.
  package mutating func personMoved(to shown: CGFloat?, fit: CGFloat, typing: Bool) {
    guard before != nil else {
      return
    }
    moved = true
    guard let shown else {
      return
    }
    guard shown > fit else {
      before = nil
      return
    }
    if typing {
      zoom = shown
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
