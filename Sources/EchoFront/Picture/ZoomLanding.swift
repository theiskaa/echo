import CoreGraphics
import EchoModel

/// Where a zoom let go, or asked for, comes to rest on the stage, in the room the picture has at that zoom: the scale
/// of the picture's view as laid out now that shows it there, where the scroll view stands on the stage and is
/// scrolled to once laid out there, and what of the display shows. It rests about the zoom's anchor, or with a middle
/// it is given in the middle of what shows, kept inside the picture as it scrolls there (``PictureScroll``). The way
/// there (``ZoomSettle``) starts where the picture shows now and ends there, wherever the scroll view stands meanwhile.
/// Pure.
package struct ZoomLanding: Equatable {
  /// The scale of the picture's view as laid out now that shows it at the zoom it rests at.
  package let scale: CGFloat
  /// Where the scroll view stands on the stage at rest.
  package let frame: CGRect
  /// Where it is scrolled to at rest.
  package let offset: CGPoint
  /// What of the display shows at rest.
  package let part: ShownPart
  /// The middle it was asked to rest about, as shares of the display, which it keeps as the room under it changes;
  /// nil for one that rests about the zoom's anchor.
  package let middle: CGPoint?
  /// How much of the scroll view shows uncovered at rest, in points.
  package let room: CGSize
  // The picture's size as laid out there, in points.
  private let size: CGSize

  /// Where a zoom comes to rest.
  ///
  /// - Parameters:
  ///   - pinch: The zoom.
  ///   - target: The zoom it rests at, in screen points for each of the Mac's points.
  ///   - stands: Where the scroll view stands on the stage at that zoom, and how much of it shows uncovered.
  ///   - scroll: How the picture scrolls as laid out at that zoom in that room.
  ///   - picture: The picture's view's size as laid out now, in points.
  ///   - coverTop: How much of the stage's top is covered now.
  ///   - middle: The middle of what shows there, as shares of the display; nil to rest about the zoom's anchor.
  package init(
    _ pinch: PicturePinch,
    at target: CGFloat,
    stands: (frame: CGRect, shown: CGSize),
    scroll: PictureScroll,
    picture: CGSize,
    coverTop: CGFloat,
    middle: CGPoint?
  ) {
    let scale = pinch.scale(for: target)
    let anchored =
      middle.map { ShownPart.offset(middle: $0, room: stands.shown, picture: scroll.size) }
      ?? pinch.offset(scale: scale, picture: picture, in: stands.frame, shown: stands.shown, coverTop: coverTop)
    self.init(scale: scale, frame: stands.frame, offset: anchored, middle: middle, room: stands.shown, scroll: scroll)
  }

  // A landing at `scale`, scrolled as near `offset` as the picture as laid out there lets it.
  private init(scale: CGFloat, frame: CGRect, offset: CGPoint, middle: CGPoint?, room: CGSize, scroll: PictureScroll) {
    self.scale = scale
    self.frame = frame
    self.offset = scroll.offset(offset, room: room)
    part = ShownPart(offset: self.offset, room: room, picture: scroll.size)
    self.middle = middle
    self.room = room
    size = scroll.size
  }

  /// The same landing in the room the picture has there now, as Echo's keyboard, the keys row or the strip of typed
  /// text over it came or went while it settles: about the middle it was asked for, else scrolled where it was, kept
  /// inside the picture.
  ///
  /// - Parameters:
  ///   - stands: Where the scroll view stands on the stage at its zoom now, and how much of it shows uncovered.
  ///   - scroll: How the picture scrolls as laid out at its zoom in that room.
  /// - Returns: The landing.
  package func moved(to stands: (frame: CGRect, shown: CGSize), scroll: PictureScroll) -> ZoomLanding {
    let wanted = middle.map { ShownPart.offset(middle: $0, room: stands.shown, picture: scroll.size) } ?? offset
    return ZoomLanding(
      scale: scale,
      frame: stands.frame,
      offset: wanted,
      middle: middle,
      room: stands.shown,
      scroll: scroll
    )
  }

  /// The landing moved the least that keeps `caret` in sight there, clear of Echo's keyboard floating over it, as the
  /// caret kept in sight moves a view at rest (``CaretMove``); as it is where the caret shows there already. The middle
  /// it was asked for stays, so a room that changes after starts from it again.
  ///
  /// - Parameters:
  ///   - caret: The caret, as shares of the display.
  ///   - scroll: How the picture scrolls as laid out at its zoom in its room.
  ///   - floating: Where Echo's keyboard floats over what shows there, from its top left, in points; nil for none.
  ///   - look: The sizes over the picture, which say how far clear of the keyboard the caret comes.
  /// - Returns: The landing.
  package func keeping(
    _ caret: CGRect,
    scroll: PictureScroll,
    clearOf floating: CGRect? = nil,
    look: PictureLook
  ) -> ZoomLanding {
    let size = scroll.size
    let caret = CGRect(
      x: caret.minX * size.width,
      y: caret.minY * size.height,
      width: caret.width * size.width,
      height: caret.height * size.height
    )
    let shown = CGRect(origin: offset, size: room)
    guard let moved = CaretMove.shown(keeping: caret, in: shown, picture: size, clearOf: floating, look: look) else {
      return self
    }
    return ZoomLanding(scale: scale, frame: frame, offset: moved, middle: middle, room: room, scroll: scroll)
  }

  /// The way there from where the picture shows now, which keeps the picture over what shows of the scroll view.
  ///
  /// - Parameters:
  ///   - scale: The scale of the picture's view as laid out that shows it now.
  ///   - origin: Where the picture's top left shows now, on the stage.
  ///   - frame: Where the scroll view stands on the stage while it settles.
  ///   - speed: How fast the scale grows as it starts, as a share of itself a second.
  ///   - drift: How fast where it seems scrolled to moves as it starts, in points a second, as a settle sent on here
  ///     moved it; nil for as its scale carries it about the point that stays still, as a pinch let go.
  ///   - response: The springs' response for a long move, in seconds.
  ///   - snap: Their response for a short one, as a snap onto a stop; nil for `response`.
  /// - Returns: The settle.
  package func settle(
    from scale: CGFloat,
    showing origin: CGPoint,
    in frame: CGRect,
    speed: CGFloat,
    drift: CGPoint? = nil,
    response: CGFloat,
    snap: CGFloat? = nil
  ) -> ZoomSettle {
    ZoomSettle(
      fromScale: scale,
      toScale: self.scale,
      fromOffset: CGPoint(x: frame.minX - origin.x, y: frame.minY - origin.y),
      toOffset: CGPoint(x: offset.x + frame.minX - self.frame.minX, y: offset.y + frame.minY - self.frame.minY),
      speed: speed,
      drift: drift,
      room: frame.size,
      picture: self.scale > 0 ? CGSize(width: size.width / self.scale, height: size.height / self.scale) : nil,
      response: response,
      snap: snap
    )
  }
}
