import SwiftUI

/// How the card of the Mac's windows lays out on the keys row, in the room above it: its windows two to a line, or more
/// where it is wide, and one fewer in the largest look, each a picture over its name or a name alone, under its title,
/// and the Mac's displays as many to a line at its foot, or fewer where their names need more room. Where its lines
/// don't all fit they scroll, whole lines and the top of the next, so what waits under them is seen. A card held taller
/// than that, as it covers the pad it stands on, has its pictures taller by as much, or with no picture shows more of
/// its lines; and where its few windows would leave it mostly empty, their pictures grow to fill it, as few to a line
/// as keep their shape (``shapes``). With no pad to cover, a line holds no more than there are windows, and a card of
/// one is no wider than it needs. Pure.
struct WindowCardLayout: Equatable {
  /// The widest the card stands beside a rail, over the picture.
  static let widest: CGFloat = 400
  /// The widest it stands for one window with no pad to cover: its name shows whole, and it covers little of the Mac.
  /// Set by eye.
  static let widestForOne: CGFloat = 280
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
  /// The flattest and the tallest a picture stands, of its width, as few windows fill the card: a window's first lines
  /// still show at the one, and little of its sides is cut at the other. Chosen by eye at each device's size.
  static let shapes: ClosedRange<CGFloat> = 0.27...0.75
  /// The most pixels a window's picture is asked for at, 1,070 by 577: at that many a Mac made each of 14 drawn windows
  /// fit the bytes one may take, and it sends none that doesn't. One shown larger is drawn up to its size.
  static let mostPixels: CGFloat = 617_390
  /// A picture's corner.
  static let corner: CGFloat = 8
  /// An app's icon beside its window's name under a picture, and between the two.
  static let icon: CGFloat = 20
  static let captionGap: CGFloat = 7
  /// The width under which a window's name takes a second line under its picture, as between full screen's sides on a
  /// phone, and that line's height beside an icon of ``icon``. Not measured: about where "Trails — TrailMap.swift" is
  /// cut at the default text size.
  static let nameWraps: CGFloat = 150
  static let secondLine: CGFloat = 16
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
  /// How tall all the lines are, or for no windows the room the words for that stand in the middle of.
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
  ///   - pill: The width the longest of the displays' names needs; zero until it is measured.
  init(
    _ card: WindowCardState,
    width: CGFloat,
    key: CGFloat,
    least: CGFloat = .zero,
    room: CGFloat,
    icon: CGFloat,
    nameLine: CGFloat,
    pill: CGFloat = .zero
  ) {
    let inside = width - (KeyRowLayout.padding + Self.side) * 2
    let columns = max(Int((inside + Self.gap) / (Self.leastOfMany + Self.gap)), Self.leastColumns)
    func share(_ count: Int) -> CGFloat {
      (inside - Self.gap * CGFloat(count - 1)) / CGFloat(count)
    }
    func count(across: Int) -> Int {
      max((card.windows.count + across - 1) / across, 1)
    }
    let most = card.look == .largePictures ? columns - 1 : columns
    let usual = least > .zero || card.windows.isEmpty ? most : min(most, card.windows.count)
    let named = card.look == .names
    // The name under a picture, so many windows to a line, and the gap over it: two lines' where they stand narrow.
    func caption(_ across: Int) -> CGFloat {
      Self.captionGap + icon + (share(across) < Self.nameWraps ? Self.secondLine * icon / Self.icon : .zero)
    }
    let side = KeyRowFit.key(key)
    let title = Self.title(key: key)
    let places = card.displays.indices
    func rows(_ across: Int) -> [Range<Int>] {
      stride(from: places.lowerBound, to: places.upperBound, by: across)
        .map { $0..<min($0 + across, places.upperBound) }
    }
    // What is left for the windows over the displays, so many to a line.
    func remains(_ across: Int) -> CGFloat {
      max(room - KeyRowLayout.padding * 2 - title - CGFloat(rows(across).count) * side, .zero)
    }
    // Fewer displays to a line while a line of windows still shows over them.
    let first = Self.ends + (named ? nameLine : share(usual) * Self.shape + caption(usual))
    let counts = 1...columns
    let fits = counts.last { share($0) >= pill } ?? 1
    let pills = remains(fits) >= first ? fits : columns
    let left = remains(pills)
    display = share(pills)
    displays = rows(pills)
    top = Self.ends
    bottom = displays.isEmpty ? Self.side - KeyRowLayout.padding : Self.ends
    let ends = top + bottom
    let rest = KeyRowLayout.padding * 2 + title + CGFloat(displays.count) * side
    let held = min(least - rest, left)

    let ideal = share(usual) * Self.shape
    // One line in a room too low for it stands flatter, rather than scroll.
    let low = max(left - ends - caption(usual), share(usual) * Self.shapes.lowerBound)
    let flat = low.rounded(.down)
    let full = ideal.rounded()
    let shaped = count(across: usual) == 1 ? min(full, flat) : full
    let own = named ? nameLine : shaped + caption(usual)
    let gap = named ? .zero : Self.gap
    let step = own + gap
    let all = ends + CGFloat(count(across: usual)) * step - gap
    scrolls = all > left
    let seen = (left - top) / step - Self.peek
    let whole = max(seen.rounded(.down), 1) + Self.peek
    let wanted = scrolls ? min(top + whole * step, left) : all
    shown = max(wanted, held)

    // A picture's height where windows so many to a line fill what the pad holds the card to.
    func filling(_ across: Int) -> CGFloat {
      let lines = CGFloat(count(across: across))
      return (held - ends + gap) / lines - gap - caption(across)
    }
    let few = !scrolls && !named && held > all && !card.windows.isEmpty
    let fewer = 1..<(few ? usual : 1)
    across = fewer.first { filling($0) >= share($0) * Self.shapes.lowerBound } ?? usual
    tile = share(across)
    if named {
      picture = .zero
    } else if few {
      picture = min(filling(across), tile * Self.shapes.upperBound)
    } else {
      picture = shaped + (scrolls ? (shown - wanted) / whole : .zero)
    }
    line = named ? own : picture + caption(across)
    between = gap
    // With no window the words for that stand in the middle of what shows.
    lines = card.windows.isEmpty ? shown - ends : CGFloat(count(across: across)) * (line + gap) - gap
  }

  /// How tall the title of a card on the keys stands (``DrawerTitle``).
  ///
  /// - Parameter key: A key's height, as scaled.
  /// - Returns: Its height.
  static func title(key: CGFloat) -> CGFloat {
    KeyRowFit.key(key) + titlePadding.top + titlePadding.bottom
  }

  /// How wide the card stands in the room across.
  ///
  /// - Parameters:
  ///   - card: What it draws.
  ///   - room: The room across.
  ///   - least: The least it stands tall: the pad it covers.
  /// - Returns: The width: all of the room, or what one window needs where the card covers no pad.
  static func width(_ card: WindowCardState, in room: CGFloat, least: CGFloat) -> CGFloat {
    least > .zero || card.windows.count != 1 ? room : min(room, widestForOne)
  }

  /// The pixels to ask for a window's picture at: those it shows at, or fewer in the same shape (``mostPixels``).
  ///
  /// - Parameters:
  ///   - size: The picture's size, in points.
  ///   - scale: The display's pixels to a point.
  /// - Returns: The size, in whole pixels.
  static func pixels(_ size: CGSize, scale: CGFloat) -> CGSize {
    let across = size.width * scale
    let down = size.height * scale
    let shrinks = sqrt(max(across * down / mostPixels, 1))
    let (wide, tall) = (across / shrinks, down / shrinks)
    return CGSize(width: wide.rounded(), height: tall.rounded())
  }
}
