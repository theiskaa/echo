import CoreGraphics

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
    scale = pinch.scale(for: target)
    let anchored =
      middle.map { ShownPart.offset(middle: $0, room: stands.shown, picture: layout.size) }
      ?? pinch.offset(scale: scale, picture: picture, in: stands.frame, shown: stands.shown, coverTop: coverTop)
    frame = stands.frame
    offset = layout.offset(anchored, room: stands.shown)
    part = ShownPart(offset: offset, room: stands.shown, picture: layout.size)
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
