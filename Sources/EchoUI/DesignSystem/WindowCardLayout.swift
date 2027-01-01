import SwiftUI

/// How the card of the Mac's windows lays out on the keys row, in the room above it: its windows two to a line, or more
/// where it is wide, and one fewer in the largest look, each a picture over its name or a name alone, under its title,
/// and the Mac's displays at its foot, as many to a line as their names leave room for. Names alone stand as many to a
/// line as show whole, one on a phone, their lines lower where that shows more of them, and over a pad they keep to it.
/// Where its lines don't all fit they scroll, whole lines and the top of the next, so what waits under them is seen. A
/// card held taller than that, as it covers the pad it stands on, has its pictures taller by as much, or with no
/// picture shows more of its lines; and where its few windows would leave it mostly empty, their pictures grow to fill
/// it, as few to a line as keep their shape (``shapes``). With no pad to cover, a line holds no more than there are
/// windows, and a card of one is no wider than it needs. Beside the keys' rail it lies along the sideways picture's
/// foot instead, no taller than leaves half the picture in sight but where a line of windows needs it: a line and the
/// top of the next, each window as wide whatever their number, and the displays beside its title where they have the
/// room. Pure.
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
  /// Between two displays beside the title.
  static let titledGap = Spacing.s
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
  /// An app's icon beside its window's name with no picture, a line of those, and the lowest that line goes to show
  /// more of them: a finger's 44 pt, which still holds a name over its app's.
  static let nameIcon: CGFloat = 32
  static let nameLine: CGFloat = 52
  static let nameLineLeast: CGFloat = 44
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
  // How much of the line after the last whole one shows where they scroll: of a picture its top, and of a name half, as
  // it stands in the middle of its line.
  private static let peek: CGFloat = 0.22
  private static let peekNamed: CGFloat = 0.5
  // Across at any width where two are no narrower than a name needs at the person's text size, as they are between full
  // screen's sides at a phone's largest sizes, and the least width of a window where the card has room for more.
  private static let leastColumns = 2
  private static let leastOfTwo: CGFloat = 90
  private static let leastOfMany: CGFloat = 190
  // The least width of a window on a card along a picture's foot, and in the largest look, at the text's usual size:
  // four and three to a line on a 17 Pro, three and two on an SE. Chosen by eye.
  private static let leastLying: CGFloat = 130
  private static let leastLyingLarge: CGFloat = 180
  // How wide a display stands beside the title, where its name needs no more: two with room round them on a 17 Pro.
  // Chosen by eye.
  private static let titledDisplay: CGFloat = 168
  // The least width of a name with no picture where the card has room for more than one: at two to a line on a phone,
  // 171 pt each, "Trails — TrailMap.swift" was cut.
  private static let leastNamed: CGFloat = 220
  // How far a display's name shrinks on a card along a picture's foot before the displays leave the title's line, or
  // share one under the windows no more, which covers more of the picture. Chosen by eye: on an SE two need it at 0.97.
  private static let nameShrinks: CGFloat = 0.75
  // The fewest names' lines in sight where the pad under the card is lower than that, and the fewest lines of any look
  // where half the picture is.
  private static let fewestNamed: CGFloat = 3
  private static let fewestLying: CGFloat = 1

  /// The card's width: what it is given, or less for a few windows along a picture's foot.
  let width: CGFloat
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
  /// The displays' places in their order, line by line at the card's foot.
  let displays: [Range<Int>]
  /// Whether they stand beside the title instead.
  let titled: Bool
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
  ///   - lying: How tall it lies along a picture's foot, or taller where a line of windows needs it; nil where it
  ///     stands.
  ///   - icon: An app's icon's height under a picture, as scaled, which its window's name has too.
  ///   - nameLine: A line's height with no picture, as scaled.
  ///   - pill: The width the longest of the displays' names needs; zero until it is measured.
  ///   - heading: The title's width; zero until it is measured.
  init(
    _ card: WindowCardState,
    width: CGFloat,
    key: CGFloat,
    least: CGFloat = .zero,
    room: CGFloat,
    lying: CGFloat? = nil,
    icon: CGFloat,
    nameLine: CGFloat,
    pill: CGFloat = .zero,
    heading: CGFloat = .zero
  ) {
    let inside = width - (KeyRowLayout.padding + Self.side) * 2
    func columns(_ least: CGFloat) -> Int {
      Int((inside + Self.gap) / (least + Self.gap))
    }
    // How much larger than usual the person's text is.
    let grown = nameLine / Self.nameLine
    let few = min(max(columns(Self.leastOfTwo * grown), 1), Self.leastColumns)
    let pictured = max(columns(lying == nil ? Self.leastOfMany : Self.leastLying * grown), few)
    func share(_ count: Int) -> CGFloat {
      (inside - Self.gap * CGFloat(count - 1)) / CGFloat(count)
    }
    func count(across: Int) -> Int {
      max((card.windows.count + across - 1) / across, 1)
    }
    let most =
      switch card.look {
      case .pictures: pictured
      case .largePictures: lying == nil ? max(pictured - 1, 1) : max(columns(Self.leastLyingLarge * grown), 1)
      case .names: max(columns(Self.leastNamed * grown), 1)
      }
    let usual = least > .zero || lying != nil || card.windows.isEmpty ? most : min(most, card.windows.count)
    let named = card.look == .names
    let peek = named ? Self.peekNamed : Self.peek
    // The name under a picture, so many windows to a line, and the gap over it: two lines' where they stand narrow, but
    // not where the card lies low.
    func caption(_ across: Int) -> CGFloat {
      let wraps = lying == nil && share(across) < Self.nameWraps * grown
      return Self.captionGap + icon + (wraps ? Self.secondLine * icon / Self.icon : .zero)
    }
    let side = KeyRowFit.key(key)
    let title = Self.title(key: key)
    // A display's share of the title's line, between the title and the two circles at its end.
    let free = inside - heading - ControlLayout.miniButton * 2 - ControlLayout.miniGap * 3
    let beside = (free + Self.titledGap) / CGFloat(max(card.displays.count, 1)) - Self.titledGap
    // The least a display takes across: its name whole, or along a picture's foot a little smaller.
    let narrowest = lying == nil ? pill : pill * Self.nameShrinks
    titled = lying != nil && !card.displays.isEmpty && beside >= narrowest
    let places = titled ? .zero..<0 : card.displays.indices
    func rows(_ across: Int) -> [Range<Int>] {
      stride(from: places.lowerBound, to: places.upperBound, by: across)
        .map { $0..<min($0 + across, places.upperBound) }
    }
    // What is left for the windows over the displays, so many to a line.
    func remains(_ across: Int) -> CGFloat {
      max(room - KeyRowLayout.padding * 2 - title - CGFloat(rows(across).count) * side, .zero)
    }
    // Fewer displays to a line while a line of windows still shows over them.
    let lowest = Self.nameLineLeast * grown
    let first = Self.ends + (named ? lowest : share(usual) * Self.shape + caption(usual))
    let counts = 1...(lying == nil ? pictured : max(card.displays.count, 1))
    let fits = counts.last { share($0) >= narrowest } ?? 1
    let pills = remains(fits) >= first ? fits : counts.upperBound
    display = titled ? min(max(Self.titledDisplay, pill), beside) : share(pills)
    displays = rows(pills)
    top = Self.ends
    bottom = displays.isEmpty ? Self.side - KeyRowLayout.padding : Self.ends
    let ends = top + bottom
    let chrome = KeyRowLayout.padding * 2 + title + CGFloat(displays.count) * side
    let over = least - chrome
    // What holds the windows lower than the room does, a picture half in sight or names' pad, but for a few lines.
    let lower = lying.map { $0 - chrome } ?? (named && least > .zero ? over : nil)
    let fewest = lying == nil ? Self.fewestNamed : Self.fewestLying
    let flattest = named ? lowest : share(usual) * Self.shapes.lowerBound + caption(usual) + Self.gap
    let left = min(remains(pills), lower.map { max($0, Self.ends + (fewest + peek) * flattest) } ?? .infinity)
    let held = min(over, left)

    let ideal = share(usual) * Self.shape
    // Where a line, and the top of the next where there is one, would stand lower than that, pictures stand flatter.
    let single = count(across: usual) == 1
    let fitting = single ? left - ends : (left - top) / (1 + peek) - Self.gap
    let low = max(fitting - caption(usual), share(usual) * Self.shapes.lowerBound)
    let shaped = min(ideal.rounded(), low.rounded(.down))
    let own =
      named
      ? Self.line(of: count(across: usual), in: left - top, foot: bottom, peek: peek, lowest...nameLine)
      : shaped + caption(usual)
    let gap = named ? .zero : Self.gap
    let step = own + gap
    let all = ends + CGFloat(count(across: usual)) * step - gap
    scrolls = all > left
    let seen = (left - top) / step - peek
    let whole = max(seen.rounded(.down), 1) + peek
    let wanted = scrolls ? min(top + whole * step, left) : all
    shown = max(wanted, held)

    // A picture's height where windows so many to a line fill what the pad holds the card to.
    func filling(_ across: Int) -> CGFloat {
      let lines = CGFloat(count(across: across))
      return (held - ends + gap) / lines - gap - caption(across)
    }
    let grows = !scrolls && !named && held > all && !card.windows.isEmpty
    let fewer = 1..<(grows ? usual : 1)
    let columns = fewer.first { filling($0) >= share($0) * Self.shapes.lowerBound } ?? usual
    tile = share(columns)
    // No wider along a picture's foot than its few windows need, or two, where no display stands beside the title.
    let narrows = lying != nil && card.displays.isEmpty && !card.windows.isEmpty
    across = narrows ? min(max(card.windows.count, Self.leastColumns), columns) : columns
    self.width = width - (tile + Self.gap) * CGFloat(columns - across)
    if named {
      picture = .zero
    } else if grows {
      picture = min(filling(across), tile * Self.shapes.upperBound)
    } else {
      picture = shaped + (scrolls ? (shown - wanted) / whole : .zero)
    }
    line = named ? own : picture + caption(across)
    between = gap
    // With no window the words for that stand in the middle of what shows.
    lines = card.windows.isEmpty ? shown - ends : CGFloat(count(across: across)) * (line + gap) - gap
  }

  // How tall each of `count` names' lines stands in `room`, over as much at its `foot` once they all show: as tall as
  // that, or as whole ones and the top of the next, and between the two heights.
  private static func line(
    of count: Int,
    in room: CGFloat,
    foot: CGFloat,
    peek: CGFloat,
    _ heights: ClosedRange<CGFloat>
  ) -> CGFloat {
    let all = (room - foot) / CGFloat(count)
    guard all < heights.lowerBound else {
      return min(all.rounded(.down), heights.upperBound)
    }
    let most = room / heights.lowerBound - peek
    let whole = max(most.rounded(.down), 1)
    let each = room / (whole + peek)
    return max(min(each.rounded(.down), heights.upperBound), heights.lowerBound)
  }

  /// How tall the title of a card on the keys stands (``DrawerTitle``).
  ///
  /// - Parameter key: A key's height, as scaled.
  /// - Returns: Its height.
  static func title(key: CGFloat) -> CGFloat {
    KeyRowFit.key(key) + titlePadding.top + titlePadding.bottom
  }

  /// How wide the card stands in the room across, as it is laid out at.
  ///
  /// - Parameters:
  ///   - card: What it draws.
  ///   - room: The room across.
  ///   - least: The least it stands tall: the pad it covers.
  ///   - lies: Whether it lies along a picture's foot, where its layout makes it narrower itself.
  /// - Returns: The width: all of the room, or what one window needs where the card covers no pad.
  static func width(_ card: WindowCardState, in room: CGFloat, least: CGFloat, lies: Bool = false) -> CGFloat {
    least > .zero || lies || card.windows.count != 1 ? room : min(room, widestForOne)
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
