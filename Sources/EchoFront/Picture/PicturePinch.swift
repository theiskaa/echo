import CoreGraphics
import EchoModel

/// A zoom of the picture under way on the stage, by fingers or a trackpad, or asked for: the share of the picture held
/// under the anchor, the size it began at, the size the picture's view is laid out at, which a transform of what it
/// holds scales from while it moves, and the size shown and where the anchor stands now. Pure.
package struct PicturePinch {
  /// The share of the picture held under the anchor.
  package let anchor: CGPoint
  /// The size it began at.
  package let from: CGFloat
  /// The size the picture's view is laid out at.
  package let laidOut: CGFloat
  /// The size shown now.
  package var shown: CGFloat
  /// Where the anchor stands on the stage now.
  package var at: CGPoint
  /// The share of the room beside a picture narrower than what shows that is before it: half, centred, but where a fold
  /// stands it on one side at Fit, so a zoom starts from there.
  package private(set) var lead: CGFloat
  /// Whether a picture shorter than what shows stays at its top, as where it stands there at Fit, rather than anywhere
  /// down it.
  package private(set) var atTop: Bool

  /// Creates the pinch.
  ///
  /// - Parameters:
  ///   - anchor: The share of the picture held under the anchor.
  ///   - from: The size it began at.
  ///   - laidOut: The size the picture's view is laid out at.
  ///   - shown: The size shown now.
  ///   - at: Where the anchor stands on the stage now.
  ///   - lead: The share of the room beside a narrow picture that is before it; half, centred, unless said.
  ///   - atTop: Whether a picture shorter than what shows stays at its top; anywhere down it unless said.
  package init(
    anchor: CGPoint,
    from: CGFloat,
    laidOut: CGFloat,
    shown: CGFloat,
    at: CGPoint,
    lead: CGFloat = PictureRoom.centred,
    atTop: Bool = false
  ) {
    self.lead = lead
    self.atTop = atTop
    self.anchor = anchor
    self.from = from
    self.laidOut = laidOut
    self.shown = shown
    self.at = at
  }

  /// The size the fingers ask for as they have spread this far: the size it began at, grown as they spread since they
  /// landed. A pinch the stage lets through only once the fingers have spread a little counts from their landing all
  /// the same, so the picture is at once where they say rather than losing what they spread first.
  ///
  /// - Parameter spread: How far they have spread since they landed, as the gesture measures it.
  /// - Returns: The size.
  package func asked(at spread: CGFloat) -> CGFloat {
    from * spread
  }

  /// Where the picture scrolls to, at a scale of its view as laid out, so the anchor stays where it stands: the
  /// anchor's share of the picture under it, but a picture narrower than what shows centred across, or with its
  /// ``lead`` before it. Down, a picture shorter than what shows stays anywhere inside it, or ``atTop``, and one taller
  /// keeps covering it, so the band it may stand in narrows to nothing as it fills what shows and widens again past it:
  /// as it grows from Fit, where it may stand lower than the top, it keeps the anchor where it stands, and as it grows
  /// past what shows it moves on from where it stood rather than jumping to the anchor, which it then nears as it
  /// grows.
  ///
  /// - Parameters:
  ///   - scale: The scale of the picture's view.
  ///   - picture: The picture's view's size as laid out, in points.
  ///   - room: What shows of the stage, uncovered, in points.
  ///   - at: Where the anchor stands, from the top left of what shows.
  /// - Returns: The top left of what shows, in the scaled picture's points.
  package func offset(scale: CGFloat, picture: CGSize, room: CGSize, at: CGPoint) -> CGPoint {
    let size = CGSize(width: picture.width * scale, height: picture.height * scale)
    let past = size.height - room.height
    return CGPoint(
      x: size.width < room.width
        ? -(room.width - size.width) * lead : Self.within(anchor.x * size.width - at.x, size.width - room.width),
      y: atTop && past < .zero ? .zero : Self.within(anchor.y * size.height - at.y, past)
    )
  }

  /// Where the scroll view scrolls to, standing at `frame` on the stage with `shown` of it uncovered below `coverTop`
  /// of its top, so the anchor stays where it stands on the stage (``offset(scale:picture:room:at:)``). At Fit the
  /// scroll view is the picture's own frame, wherever that stands, so a picture pinched smaller shrinks to its middle.
  ///
  /// - Parameters:
  ///   - scale: The scale of the picture's view.
  ///   - picture: The picture's view's size as laid out, in points.
  ///   - frame: Where the scroll view stands on the stage.
  ///   - shown: How much of it shows uncovered, in points.
  ///   - coverTop: How much of its top is covered.
  /// - Returns: Where it scrolls to, in the scaled picture's points.
  package func offset(scale: CGFloat, picture: CGSize, in frame: CGRect, shown: CGSize, coverTop: CGFloat) -> CGPoint {
    let at = CGPoint(x: at.x - frame.minX, y: at.y - frame.minY - coverTop)
    let atFit = abs(frame.width - picture.width) < 1 && abs(frame.height - picture.height) < 1
    var pinch = self
    pinch.lead = atFit ? PictureRoom.centred : lead
    pinch.atTop = atTop && !atFit
    let offset = pinch.offset(scale: scale, picture: picture, room: shown, at: at)
    return CGPoint(x: offset.x, y: offset.y - coverTop)
  }

  // An offset kept between none and `past`, how far the picture reaches past what shows, less than none where it is
  // shorter: so a picture larger than what shows covers it, and one smaller stays inside it.
  private static func within(_ offset: CGFloat, _ past: CGFloat) -> CGFloat {
    min(max(offset, min(past, .zero)), max(past, .zero))
  }

  /// How far the transform of what the picture's view holds scales it as laid out, to show `value`.
  ///
  /// - Parameter value: The size to show.
  /// - Returns: The scale.
  package func scale(for value: CGFloat) -> CGFloat {
    laidOut > 0 ? value / laidOut : 1
  }
}
