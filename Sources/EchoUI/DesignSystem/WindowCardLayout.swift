import SwiftUI

/// How the card of the Mac's windows lays out on the keys row, in the room above it: its windows two to a line, or more
/// where it is wide, and one fewer in the largest look, each a picture over its name or a name alone, under its title,
/// and the Mac's displays as many to a line at its foot. Where its lines don't all fit they scroll, whole lines and the
/// top of the next, so what waits under them is seen. A card held taller than that, as it covers the pad it stands on,
/// has its pictures taller by as much, or with no picture shows more of its lines. Pure.
struct WindowCardLayout: Equatable {
  /// The widest the card stands beside a rail, over the picture.
  static let widest: CGFloat = 400
  /// The tallest it stands, where the room above the row is taller and the pad it covers isn't.
  static let tallest: CGFloat = 412
  /// How far its windows stand in from its sides, as its title's words do.
  static let side = KeyRowLayout.panelInset
  /// Round the title and the circles beside it, which end where the windows under them do.
  static let titlePadding = EdgeInsets(top: 4, leading: side, bottom: 4, trailing: side)
  /// Between two windows, across, and down between two pictures' lines.
  static let gap: CGFloat = 12
  /// A picture's height, of its width: the top of a window, where its name and first lines are.
  static let shape: CGFloat = 0.54
  /// A picture's corner.
  static let corner: CGFloat = 8
  /// An app's icon beside its window's name under a picture, and between the two.
  static let icon: CGFloat = 20
  static let captionGap: CGFloat = 7
  /// An app's icon beside its window's name with no picture, and a line of those.
  static let nameIcon: CGFloat = 32
  static let nameLine: CGFloat = 52
  /// How far the fill of a window pressed reaches past it, and its corner.
  static let reach: CGFloat = 6
  static let fillCorner = corner + reach
  /// A window's size while it is pressed.
  static let pressedScale: CGFloat = 0.96
  /// Between a picture and the ring round it where it is the window in front, so nothing of the window is covered.
  static let ringGap: CGFloat = 1
  /// A picture's edge.
  static let edge: CGFloat = 0.5
  /// The blur of the shade it casts: where it stands taller than the pad it lies over the Mac's picture.
  static let shade: CGFloat = 16
  static let shadeDrop: CGFloat = 4
  /// The blur of the shade a window's picture casts on the card, and how far it falls.
  static let tileShade: CGFloat = 5
  static let tileShadeDrop: CGFloat = 2
  /// How far a display's pill stands in from its line, over and under.
  static let displayInset: CGFloat = 5
  /// How far past the card's top and sides its windows are drawn as they fly to it, never over the keys under it: as
  /// far as a window of Echo's goes.
  static let flight: CGFloat = 2_000
  /// How tall the fade is where a line goes under the card's title or its foot: tall enough that a picture melts away
  /// there rather than being cut.
  static let fade: CGFloat = 24
  // Over the first line, and under the last where the displays stand under it.
  private static let ends: CGFloat = 4
  // How much of the line after the last whole one shows where they scroll.
  private static let peek: CGFloat = 0.22
  // Across at any width, and the least width of a window where the card has room for more.
  private static let leastColumns = 2
  private static let leastOfMany: CGFloat = 190

  /// How many windows stand on a line.
  let across: Int
  /// A window's width, and a display's.
  let tile: CGFloat
  let display: CGFloat
  /// A picture's height.
  let picture: CGFloat
  /// A line's height, and what stands between two.
  let line: CGFloat
  let between: CGFloat
  /// How tall all the lines are, one for no windows, whose place the words for that take.
  let lines: CGFloat
  /// Over the first line, and under the last.
  let top: CGFloat
  let bottom: CGFloat
  /// The displays' places in their order, line by line.
  let displays: [Range<Int>]
  /// How tall the windows' part shows, and whether it scrolls, as they don't all fit.
  let shown: CGFloat
  let scrolls: Bool

  /// Lays the card out.
  ///
  /// - Parameters:
  ///   - card: What it draws.
  ///   - width: Its width.
  ///   - key: A key's height, as scaled, which its title's buttons and a display have.
  ///   - least: The least it stands tall, as the room has it: the pad it covers.
  ///   - room: The most it may stand tall.
  ///   - icon: An app's icon's height under a picture, as scaled, which its window's name has too.
  ///   - nameLine: A line's height with no picture, as scaled.
  init(
    _ card: WindowCardState,
    width: CGFloat,
    key: CGFloat,
    least: CGFloat = .zero,
    room: CGFloat,
    icon: CGFloat,
    nameLine: CGFloat
  ) {
    let inside = width - (KeyRowLayout.padding + Self.side) * 2
    let columns = max(Int((inside + Self.gap) / (Self.leastOfMany + Self.gap)), Self.leastColumns)
    func share(_ count: Int) -> CGFloat {
      (inside - Self.gap * CGFloat(count - 1)) / CGFloat(count)
    }
    display = share(columns)
    across = card.look == .largePictures ? columns - 1 : columns
    tile = share(across)
    let named = card.look == .names
    let ideal = tile * Self.shape
    let shaped = ideal.rounded()
    let own = named ? nameLine : shaped + Self.captionGap + icon
    between = named ? .zero : Self.gap
    let places = card.displays.indices
    displays = stride(from: places.lowerBound, to: places.upperBound, by: columns)
      .map { $0..<min($0 + columns, places.upperBound) }
    top = Self.ends
    bottom = displays.isEmpty ? Self.side - KeyRowLayout.padding : Self.ends

    let count = max((card.windows.count + across - 1) / across, 1)
    let step = own + between
    let all = top + CGFloat(count) * step - between + bottom
    let side = KeyRowFit.key(key)
    let title = side + Self.titlePadding.top + Self.titlePadding.bottom
    let rest = KeyRowLayout.padding * 2 + title + CGFloat(displays.count) * side
    let left = max(room - rest, .zero)
    scrolls = all > left
    let fits = (left - top) / step - Self.peek
    let whole = max(fits.rounded(.down), 1) + Self.peek
    let wanted = scrolls ? min(top + whole * step, left) : all
    shown = max(wanted, min(least - rest, left))
    let taller = scrolls && !named ? (shown - wanted) / whole : .zero
    picture = named ? .zero : shaped + taller
    line = own + taller
    lines = CGFloat(count) * (line + between) - between
  }

  /// Where a tile waits whose window is nowhere in the picture: a little under its place, and a little smaller.
  ///
  /// - Parameter place: Its place.
  /// - Returns: Where it waits.
  static func waits(under place: CGRect) -> CGRect {
    place.insetBy(dx: place.width * 0.04, dy: place.height * 0.04)
      .offsetBy(dx: .zero, dy: 20)
  }
}
