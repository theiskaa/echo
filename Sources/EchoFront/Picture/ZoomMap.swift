import CoreGraphics
import EchoModel

/// The map of the Mac's display in the corner of what shows of its picture while zoomed past Fit: the display's outline
/// in its shape, with the part that shows outlined in it. On a Mac it stays while zoomed; on a phone and an iPad, where
/// it would cover what fingers reach for, it shows while the person moves the view and goes ``hold`` after the last
/// move. It goes at Fit and while Echo's keyboard is up, as the typing zoom follows the caret, unless the person asks
/// for it back then; while it is away for the keyboard, a small button brings it back, and another takes the view back
/// to the person's last click, moving only the view. A tap on it goes back to Fit; a drag in it moves the view to have
/// the point under the finger in its middle. While Trackpad mode's pointer pushes the view along, the map's edge it
/// pushes toward is lined in the accent. Pure.
package enum ZoomMap {
  // The display's middle, as shares of it.
  private static let middle = CGPoint(x: 0.5, y: 0.5)

  /// How long the map holds after the person last moved the view, where it shows only then: longer than the zoom hint
  /// (``ZoomHint/hold``), as a finger may be on its way to it. A starting value, not measured.
  package static let hold = Duration.seconds(2)

  /// Whether the map shows.
  ///
  /// - Parameters:
  ///   - zoomed: Whether the zoom is past Fit.
  ///   - typing: Whether Echo's keyboard is up.
  ///   - asked: Whether the person asked for it back while the keyboard is up.
  ///   - moving: Whether the person moves the view, or did a moment ago; true where the map stays while zoomed.
  /// - Returns: Whether it shows.
  package static func shows(zoomed: Bool, typing: Bool, asked: Bool = false, moving: Bool = true) -> Bool {
    zoomed && (typing ? asked : moving)
  }

  /// Whether the button that brings the map back shows: while zoomed and the map is away for Echo's keyboard.
  ///
  /// - Parameters:
  ///   - zoomed: Whether the zoom is past Fit.
  ///   - typing: Whether Echo's keyboard is up.
  ///   - asked: Whether the person asked for the map back.
  /// - Returns: Whether it shows.
  package static func offers(zoomed: Bool, typing: Bool, asked: Bool) -> Bool {
    zoomed && typing && !asked
  }

  /// Whether the button that takes the view back to the person's last click shows: while zoomed with Echo's keyboard
  /// up, once they clicked.
  ///
  /// - Parameters:
  ///   - zoomed: Whether the zoom is past Fit.
  ///   - typing: Whether Echo's keyboard is up.
  ///   - clicked: Whether a click is known.
  /// - Returns: Whether it shows.
  package static func offersBack(zoomed: Bool, typing: Bool, clicked: Bool) -> Bool {
    zoomed && typing && clicked
  }

  /// The map's size: the display's shape, as large as fits ``PictureLook/map``.
  ///
  /// - Parameters:
  ///   - display: The display's size.
  ///   - look: The sizes over the picture, which give the map's room.
  /// - Returns: The map's size; none for a display of no size.
  package static func size(_ display: CGSize, look: PictureLook) -> CGSize {
    guard display.width > 0, display.height > 0 else {
      return .zero
    }
    let room = look.map
    let scale = min(room.width / display.width, room.height / display.height)
    return CGSize(width: display.width * scale, height: display.height * scale)
  }

  /// The part that shows, in the map.
  ///
  /// - Parameters:
  ///   - shown: What of the display shows, as shares of it.
  ///   - map: The map's size.
  /// - Returns: Its frame in the map; none where nothing of the display shows.
  package static func part(_ shown: CGRect, in map: CGSize) -> CGRect {
    let whole = CGRect(x: 0, y: 0, width: 1, height: 1)
    let part = shown.intersection(whole)
    guard !part.isNull else {
      return .zero
    }
    return CGRect(
      x: part.minX * map.width,
      y: part.minY * map.height,
      width: part.width * map.width,
      height: part.height * map.height
    )
  }

  /// The lines along the map's edges the pointer pushes the view toward: the right edge for a push right, the top for
  /// a push up, and so on, two for a push into a corner.
  ///
  /// - Parameters:
  ///   - way: Which way the view is pushed, by sign across and down; none for no push.
  ///   - map: The map's size.
  /// - Returns: Each line's ends, in the map's points.
  package static func edges(_ way: CGPoint, in map: CGSize) -> [(from: CGPoint, to: CGPoint)] {
    let left = CGPoint(x: 0, y: 0)
    let right = CGPoint(x: map.width, y: 0)
    let foot = CGPoint(x: 0, y: map.height)
    let corner = CGPoint(x: map.width, y: map.height)
    var lines: [(from: CGPoint, to: CGPoint)] = []
    if way.x < 0 {
      lines.append((left, foot))
    } else if way.x > 0 {
      lines.append((right, corner))
    }
    if way.y < 0 {
      lines.append((left, right))
    } else if way.y > 0 {
      lines.append((foot, corner))
    }
    return lines
  }

  /// Where the speaker stands over the picture, with the room the map keeps clear around it: in the top trailing
  /// corner of the picture's card, counted from its top left.
  ///
  /// - Parameters:
  ///   - card: The picture's card, from the top left.
  ///   - look: The sizes over the picture, which give the speaker's and the room round it.
  /// - Returns: The room.
  package static func speakerRoom(in card: CGRect, look: PictureLook) -> CGRect {
    CGRect(
      x: card.maxX - look.soundInset - look.soundButton,
      y: card.minY + look.soundInset,
      width: look.soundButton,
      height: look.soundButton
    )
    .insetBy(dx: -look.mapInset, dy: -look.mapInset)
  }

  /// Where the map's top trailing corner stands so it never lies under the speaker: where it is, unless what it reaches
  /// across to would be under the speaker's room, where it stands just below that room instead.
  ///
  /// - Parameters:
  ///   - corner: The map's top trailing corner as it would stand, from the top left.
  ///   - reach: How far across the map and anything beside it reaches toward the speaker.
  ///   - speaker: The speaker's room (``speakerRoom(in:look:)``).
  /// - Returns: The corner.
  package static func corner(_ corner: CGPoint, reach: CGFloat, clearOf speaker: CGRect) -> CGPoint {
    guard reach > speaker.minX, corner.y < speaker.maxY else {
      return corner
    }
    return CGPoint(x: corner.x, y: speaker.maxY)
  }

  /// The place of the display a point of the map stands for, kept on the display.
  ///
  /// - Parameters:
  ///   - point: The point, in the map's points.
  ///   - map: The map's size.
  /// - Returns: The place, as shares of the display across and down; the middle for a map of no size.
  package static func place(_ point: CGPoint, in map: CGSize) -> CGPoint {
    guard map.width > 0, map.height > 0 else {
      return middle
    }
    return CGPoint(x: min(max(point.x / map.width, 0), 1), y: min(max(point.y / map.height, 0), 1))
  }
}
