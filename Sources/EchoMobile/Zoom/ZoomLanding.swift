import CoreGraphics
import EchoFront

/// Where a zoom let go, or asked for, comes to rest on the stage, in the room the picture has at that zoom: the scale
/// of the picture's view as laid out now that shows it there, where the scroll view stands on the stage and is
/// scrolled to once laid out there, and what of the display shows. It rests about the zoom's anchor, or with a middle
/// it is given in the middle of what shows, kept inside the picture as its layout there keeps it. The way there
/// (``ZoomSettle``) starts where the picture shows now and ends there, wherever the scroll view stands meanwhile. Pure.
nonisolated struct ZoomLanding: Equatable {
  /// The scale of the picture's view as laid out now that shows it at the zoom it rests at.
  let scale: CGFloat
  /// Where the scroll view stands on the stage at rest.
  let frame: CGRect
  /// Where it is scrolled to at rest.
  let offset: CGPoint
  /// What of the display shows at rest.
  let part: ShownPart
  /// The middle it was asked to rest about, as shares of the display, which it keeps as the room under it changes;
  /// nil for one that rests about the zoom's anchor.
  let middle: CGPoint?
  /// How much of the scroll view shows uncovered at rest, in points.
  let room: CGSize

  /// Where a zoom comes to rest.
  ///
  /// - Parameters:
  ///   - pinch: The zoom.
  ///   - target: The zoom it rests at, in screen points for each of the Mac's points.
  ///   - stands: Where the scroll view stands on the stage at that zoom, and how much of it shows uncovered.
  ///   - layout: The picture as laid out at that zoom in that room.
  ///   - picture: The picture's view's size as laid out now, in points.
  ///   - coverTop: How much of the stage's top is covered now.
  ///   - middle: The middle of what shows there, as shares of the display; nil to rest about the zoom's anchor.
  init(
    _ pinch: StagePinch,
    at target: CGFloat,
    stands: (frame: CGRect, shown: CGSize),
    layout: StageLayout,
    picture: CGSize,
    coverTop: CGFloat,
    middle: CGPoint?
  ) {
    let scale = pinch.scale(for: target)
    let anchored =
      middle.map { ShownPart.offset(middle: $0, room: stands.shown, picture: layout.size) }
      ?? pinch.offset(scale: scale, picture: picture, in: stands.frame, shown: stands.shown, coverTop: coverTop)
    self.init(scale: scale, frame: stands.frame, offset: anchored, middle: middle, room: stands.shown, layout: layout)
  }

  // A landing at `scale`, scrolled as near `offset` as the picture as laid out there lets it.
  private init(scale: CGFloat, frame: CGRect, offset: CGPoint, middle: CGPoint?, room: CGSize, layout: StageLayout) {
    self.scale = scale
    self.frame = frame
    self.offset = layout.offset(offset, room: room)
    part = ShownPart(offset: self.offset, room: room, picture: layout.size)
    self.middle = middle
    self.room = room
  }

  /// The same landing in the room the picture has there now, as Echo's keyboard, the keys row or the strip of typed
  /// text over it came or went while it settles: about the middle it was asked for, else scrolled where it was, kept
  /// inside the picture.
  ///
  /// - Parameters:
  ///   - stands: Where the scroll view stands on the stage at its zoom now, and how much of it shows uncovered.
  ///   - layout: The picture as laid out at its zoom in that room.
  /// - Returns: The landing.
  func moved(to stands: (frame: CGRect, shown: CGSize), layout: StageLayout) -> ZoomLanding {
    let wanted = middle.map { ShownPart.offset(middle: $0, room: stands.shown, picture: layout.size) } ?? offset
    return ZoomLanding(
      scale: scale,
      frame: stands.frame,
      offset: wanted,
      middle: middle,
      room: stands.shown,
      layout: layout
    )
  }

  /// The landing moved the least that keeps `caret` in sight there, clear of Echo's keyboard floating over it, as the
  /// caret kept in sight moves a view at rest (``CaretMove``); as it is where the caret shows there already. The middle
  /// it was asked for stays, so a room that changes after starts from it again.
  ///
  /// - Parameters:
  ///   - caret: The caret, as shares of the display.
  ///   - layout: The picture as laid out at its zoom in its room.
  ///   - floating: Where Echo's keyboard floats over what shows there, from its top left, in points; nil for none.
  /// - Returns: The landing.
  func keeping(_ caret: CGRect, layout: StageLayout, clearOf floating: CGRect? = nil) -> ZoomLanding {
    let size = layout.size
    let caret = CGRect(
      x: caret.minX * size.width,
      y: caret.minY * size.height,
      width: caret.width * size.width,
      height: caret.height * size.height
    )
    let shown = CGRect(origin: offset, size: room)
    guard let moved = CaretMove.shown(keeping: caret, in: shown, picture: size, clearOf: floating) else {
      return self
    }
    return ZoomLanding(scale: scale, frame: frame, offset: moved, middle: middle, room: room, layout: layout)
  }

  /// The way there from where the picture shows now.
  ///
  /// - Parameters:
  ///   - scale: The scale of the picture's view as laid out that shows it now.
  ///   - origin: Where the picture's top left shows now, on the stage.
  ///   - frame: Where the scroll view stands on the stage while it settles.
  ///   - speed: How fast the scale grows as it starts, as a share of itself a second.
  ///   - response: The spring's response, in seconds.
  /// - Returns: The settle.
  func settle(
    from scale: CGFloat,
    showing origin: CGPoint,
    in frame: CGRect,
    speed: CGFloat,
    response: CGFloat
  ) -> ZoomSettle {
    ZoomSettle(
      fromScale: scale,
      toScale: self.scale,
      fromOffset: CGPoint(x: frame.minX - origin.x, y: frame.minY - origin.y),
      toOffset: CGPoint(x: offset.x + frame.minX - self.frame.minX, y: offset.y + frame.minY - self.frame.minY),
      speed: speed,
      response: response
    )
  }
}
