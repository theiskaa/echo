import SwiftUI

/// How the keys row stands at a width, the width deciding, never the device: three cards a gap apart, the left key's,
/// the keys' with More fixed at its end, and the tools', the arrows and the on-screen keyboard's key (``KeyRowSide``),
/// every key one cell wide, and a tool standing alone a circle as wide as the row is tall; together and centred where
/// they fit, else across the whole width with the middle scrolling, never squeezed. The middle takes room for the
/// longer of its two pages, the person's keys and the shortcut keys More swaps in, so a swap moves nothing round it.
/// Pure.
enum KeyRowFit {
  /// The row as it lays out.
  struct Layout: Equatable {
    /// The left card's keys, which stay at the leading end.
    var left: [KeyRowKey]
    /// The middle's keys, in order: the left card's joined to its start where they join it, then the person's.
    var middle: [KeyRowKey]
    /// The right card's keys across, the tools: the arrows and the on-screen keyboard's key, and any key placed before
    /// them.
    var right: [KeyRowKey]
    /// A key's height.
    var key: CGFloat
    /// A key's cell across, every key's the same.
    var cell: CGFloat
    /// The shortcut keys, which More swaps into the middle in place of the person's keys.
    var shortcuts: [KeyRowKey] = []
    /// The keys fixed at the middle card's trailing end on either page, in view however its keys scroll: More.
    var fixed: [KeyRowKey] = []
    /// The left card's keys joined to the middle's start, where the middle would show too few whole: they stay first
    /// on either page.
    var joined: [KeyRowKey] = []
    /// Whether the middle scrolls, as its keys don't all show.
    var scrolls = false
    /// How many of the middle's keys show whole.
    var whole = 0
    /// How much of the next key shows, cut at the middle's edge, of its width.
    var cut: CGFloat = 0

    /// The layout as the row tells it: every key showing, or the middle scrolling in three cards or two.
    var mode: KeyRowMode {
      guard scrolls else {
        return .fits
      }
      return left.isEmpty ? .twoCards : .threeCards
    }

    /// How many cells the middle takes room for: its longer page.
    var slots: Int {
      max(middle.count, joined.count + shortcuts.count)
    }

    /// The middle's keys on a page: the shortcut keys while swapped in, else the person's.
    ///
    /// - Parameter swapped: Whether the shortcut keys stand in the middle.
    /// - Returns: The keys, in order.
    func page(swapped: Bool) -> [KeyRowKey] {
      swapped ? joined + shortcuts : middle
    }

    /// The keys pinned at the trailing end of the shortcut keys' page, in view however the keys before them scroll:
    /// All Keys, where the page holds more keys than show whole.
    var pinnedShortcuts: [KeyRowKey] {
      let page = page(swapped: true)
      guard scrolls, page.last == .allKeys, page.count > whole else {
        return []
      }
      return [.allKeys]
    }

    /// The shortcut keys' page's keys that scroll, before its pinned keys (``pinnedShortcuts``).
    var scrollingShortcuts: [KeyRowKey] {
      let page = page(swapped: true)
      return Array(page.dropLast(pinnedShortcuts.count))
    }

    /// The room the shortcut keys' page's scrolling keys take. Where keys are pinned, the page shows whole keys only,
    /// as many as come nearest a cell each in the middle's room, the pinned ones last: so every key on it stands on one
    /// pitch, the last as far from the card's end as the first from its start, and none shows cut beside the pinned
    /// ones, where it would read as a key turned off. The scrolling keys take all but the pinned ones' cells, at that
    /// pitch, and fade only at their edge as they scroll. Else the middle's room.
    var shortcutsRoom: Layout {
      let pinned = pinnedShortcuts.count
      guard pinned > .zero else {
        return self
      }
      let shown = CGFloat(whole) + cut
      let count = max(shown.rounded(), CGFloat(pinned))
      var room = self
      room.cell = shown * cell / count
      room.whole = Int(count) - pinned
      room.cut = .zero
      return room
    }

    /// The keys a page shows whole while it rests at its start: every key where the middle doesn't scroll; else the
    /// person's keys that fit, or the shortcut keys that fit before the pinned ones, and those.
    ///
    /// - Parameter swapped: Whether the shortcut keys stand in the middle.
    /// - Returns: The keys, in order.
    func shownWhole(swapped: Bool) -> [KeyRowKey] {
      guard scrolls else {
        return page(swapped: swapped)
      }
      guard swapped else {
        return Array(middle.prefix(whole))
      }
      return Array(scrollingShortcuts.prefix(shortcutsRoom.whole)) + pinnedShortcuts
    }

    /// The card the watching bar's glass turns into as the person takes control: the middle, where the row has one,
    /// else the right card (``KeyRowGlassID``).
    var widest: KeyRowGlassID {
      middleCells == .zero ? .right : .middle
    }

    /// How many cells the middle card holds: its longer page and the keys fixed at its end.
    var middleCells: Int {
      slots + fixed.count
    }

    /// How wide the row's cards stand together, from the first's leading edge to the last's trailing edge, in a row
    /// `width` wide: every card and the gaps between them, centred, where they fit; the whole width where the middle
    /// scrolls, its side cards at the row's ends.
    ///
    /// - Parameter width: The row's width.
    /// - Returns: The width.
    func span(in width: CGFloat) -> CGFloat {
      guard !scrolls else {
        return width
      }
      let cards = [(left.count, cell), (middleCells, cell), (right.count, toolCell)]
        .filter { $0.0 > .zero }
        .map { KeyRowFit.card($0.0, cell: $0.1) }
      let gaps = CGFloat(max(cards.count - 1, .zero)) * KeyRowLayout.cardGap
      return cards.reduce(gaps, +)
    }

    /// A tool's cell across: a cell, as every key's, or, for a tool standing alone, as wide as a key is tall, so its
    /// card is a circle as tall as the row.
    var toolCell: CGFloat {
      lone ? key : cell
    }

    // Whether the tools' card holds one tool alone, a circle that takes no share of the room.
    fileprivate var lone: Bool {
      right.count == 1
    }

    // How many cells the row takes across, the middle at its longer page, those that share the room left over.
    fileprivate var cells: Int {
      left.count + middleCells + (lone ? .zero : right.count)
    }
  }

  /// A key's height at the person's text size: as scaled, but never under the touch minimum, nor over the most a key
  /// grows.
  ///
  /// - Parameter scaled: The key's height, scaled with the text.
  /// - Returns: Its height.
  static func key(_ scaled: CGFloat) -> CGFloat {
    min(max(scaled, KeyRowLayout.key), KeyRowLayout.keyMost)
  }

  /// A key's cell across at the person's text size, which grows as its height does.
  ///
  /// - Parameter scaled: The key's height, scaled with the text.
  /// - Returns: Its width.
  static func cell(_ scaled: CGFloat) -> CGFloat {
    key(scaled) * KeyRowLayout.cell / KeyRowLayout.key
  }

  /// The round highlight under a key's face across, at a key's height.
  ///
  /// - Parameter key: A key's height.
  /// - Returns: Its width.
  static func highlight(key: CGFloat) -> CGFloat {
    key * KeyRowLayout.highlight / KeyRowLayout.key
  }

  /// The round highlight under a key's face across, in a line `line` tall, which the rail's lines can be, shorter than
  /// a key: a key's own where it still stands in the line, so the key's word has the room it has in the row, else
  /// the line's.
  ///
  /// - Parameters:
  ///   - key: A key's height.
  ///   - line: The line's height.
  /// - Returns: Its width.
  static func highlight(key: CGFloat, line: CGFloat) -> CGFloat {
    let own = highlight(key: key)
    return own <= line ? own : highlight(key: line)
  }

  /// The row's height, keys this tall in it.
  ///
  /// - Parameter key: A key's height, as scaled.
  /// - Returns: Its height.
  static func height(key: CGFloat) -> CGFloat {
    Self.key(key) + KeyRowLayout.padding * 2
  }

  /// A card of `count` keys across, its padding included.
  ///
  /// - Parameters:
  ///   - count: How many keys it holds.
  ///   - cell: A key's cell across.
  /// - Returns: Its width.
  static func card(_ count: Int, cell: CGFloat) -> CGFloat {
    CGFloat(count) * cell + KeyRowLayout.padding * 2
  }

  /// The row's layout. Where its cards fit side by side, every key shows, and where the room has little to spare, as an
  /// upright phone's, the cells share it, so the row reaches the room's edges as the picture and the typing row do;
  /// where they don't fit, the middle takes the room the side cards leave it and scrolls, whole keys and the cut of
  /// the next. Where the middle would show fewer than
  /// two keys whole, the left card's keys join it in the person's order.
  ///
  /// - Parameters:
  ///   - width: The row's width.
  ///   - scaled: A key's height, as scaled.
  ///   - left: The left card's keys.
  ///   - middle: The middle's keys, in order.
  ///   - right: The right side's keys, More and the tools, each placed as ``KeyRowSide`` says.
  ///   - shortcuts: The shortcut keys More swaps into the middle, which it takes room for too.
  /// - Returns: The layout.
  static func layout(
    width: CGFloat,
    key scaled: CGFloat,
    left: [KeyRowKey],
    middle: [KeyRowKey],
    right: [KeyRowKey],
    shortcuts: [KeyRowKey] = []
  ) -> Layout {
    let side = KeyRowSide(right)
    var row = Layout(left: left, middle: middle, right: side.tools, key: key(scaled), cell: cell(scaled))
    row.shortcuts = shortcuts
    row.fixed = side.fixed
    let needed = row.span(in: .infinity)
    if needed <= width {
      return spread(row, spare: width - needed)
    }
    let three = scrolling(row, width: width)
    if !left.isEmpty, three.whole >= 2 {
      return three
    }
    var two = row
    two.left = []
    two.middle = left + middle
    two.joined = left
    return scrolling(two, width: width)
  }

  /// The row's layout for its keys card by card (``layout(width:key:left:middle:right:)``).
  ///
  /// - Parameters:
  ///   - width: The row's width.
  ///   - scaled: A key's height, as scaled.
  ///   - cards: The row's keys, card by card.
  /// - Returns: The layout.
  static func layout(width: CGFloat, key scaled: CGFloat, cards: KeyRowCards) -> Layout {
    layout(
      width: width,
      key: scaled,
      left: cards.left,
      middle: cards.middle,
      right: cards.right,
      shortcuts: cards.shortcuts
    )
  }

  /// How many cells across a line of the panel of the Mac's commands holds at the row's width: as many of the least
  /// as fit, one at least and ``KeyRowLayout/panelColumnsMost`` at most.
  ///
  /// - Parameters:
  ///   - width: The panel's room across, as the row's.
  ///   - key: A key's height, as scaled.
  /// - Returns: How many.
  static func panelColumns(width: CGFloat, key: CGFloat) -> Int {
    let fits = (width - KeyRowLayout.padding * 2) / (Self.key(key) * KeyRowLayout.panelCellLeast)
    return min(max(1, Int(fits.rounded(.down))), KeyRowLayout.panelColumnsMost)
  }

  /// A line of the panel of the Mac's commands, down: a symbol over a name over its keys.
  ///
  /// - Parameter key: A key's height, as scaled.
  /// - Returns: Its height.
  static func panelLine(key: CGFloat) -> CGFloat {
    Self.key(key) * KeyRowLayout.panelLine
  }

  /// How tall the lines of the panel of the Mac's commands stand where they don't all fit in the room above the row,
  /// as with many commands at a large text size: they scroll in what the room leaves under the panel's title. Less
  /// than a line where the room can't hold the title and a line, when the title scrolls with them.
  ///
  /// - Parameters:
  ///   - lines: How many lines the panel has.
  ///   - key: A key's height, as scaled.
  ///   - room: The most the panel may stand tall.
  ///   - title: The title's height.
  /// - Returns: The lines' height while they scroll; nil where they all fit.
  static func panelScroll(lines: Int, key: CGFloat, room: CGFloat, title: CGFloat) -> CGFloat? {
    let line = panelLine(key: key)
    let left = room - title - KeyRowLayout.padding * 2
    guard line * CGFloat(lines) > left else {
      return nil
    }
    return max(left, .zero)
  }

  /// The panel of the Mac's commands, line by line, in the person's order: as few lines as its cells allow, the
  /// commands shared among them so two lines differ by one at most, the longer first. Where a line holds three cells
  /// or more, no command stands alone; at two, an odd count leaves one.
  ///
  /// - Parameters:
  ///   - items: The commands, in order.
  ///   - cells: The most cells a line holds, one at least.
  /// - Returns: The lines.
  static func lines<Item>(_ items: [Item], cells: Int) -> [[Item]] {
    let count = (items.count + cells - 1) / cells
    guard count > .zero else {
      return []
    }
    let (across, longer) = items.count.quotientAndRemainder(dividingBy: count)
    var lines: [[Item]] = []
    var rest = items[...]
    for line in 0..<count {
      let length = across + (line < longer ? 1 : .zero)
      lines.append(Array(rest.prefix(length)))
      rest = rest.dropFirst(length)
    }
    return lines
  }

  /// A cell's width on the panel of the Mac's commands: the room inside its padding shared by its longest line's
  /// cells, so on a phone they spread across it, never wider than the most a cell takes, nor narrower than a key's
  /// cell.
  ///
  /// - Parameters:
  ///   - width: The panel's room across, as the row's.
  ///   - key: A key's height, as scaled.
  ///   - lines: Its lines (``lines(_:cells:)``), the first as long as any.
  /// - Returns: The width.
  static func panelCell<Item>(width: CGFloat, key: CGFloat, lines: [[Item]]) -> CGFloat {
    let shared = (width - KeyRowLayout.padding * 2) / CGFloat(max(lines.first?.count ?? 1, 1))
    return max(min(shared, Self.key(key) * KeyRowLayout.panelCellMost), cell(key))
  }

  // The row whose cards fit with `spare` left: each cell takes its share where none grows past a key's height, which a
  // square cell reaches; with more to spare the cells keep their width and the cards stand centred.
  private static func spread(_ row: Layout, spare: CGFloat) -> Layout {
    let count = CGFloat(row.cells)
    guard count > .zero, spare <= (row.key - row.cell) * count else {
      return row
    }
    var row = row
    row.cell += spare / count
    return row
  }

  // The row across its whole width, the middle taking what the side cards and More leave it: as many keys
  // whole as leave the next cut by three fifths to three quarters of itself, the room the cut leaves going to every
  // cell alike, so the cards stand one gap apart. Where keys stand at their largest, as at the accessibility text
  // sizes, so few show that a key cut at the edge reads as one cut off: the middle shows whole keys only, and every
  // cell takes its share of the room left, as where the cards fit.
  private static func scrolling(_ row: Layout, width: CGFloat) -> Layout {
    var row = row
    let sides = [row.left, row.right]
      .filter { !$0.isEmpty }
    let framing =
      sides.map { card($0.count, cell: .zero) + KeyRowLayout.cardGap }
      .reduce(KeyRowLayout.padding * 2 + (row.lone ? row.key : .zero), +)
    let still = [row.left.count, row.lone ? .zero : row.right.count]
      .reduce(row.fixed.count, +)
    let shown = max(width - framing - CGFloat(still) * row.cell, .zero) / row.cell
    row.scrolls = true
    if row.key >= KeyRowLayout.keyMost {
      row.whole = min(max(Int(shown.rounded(.down)), 1), row.slots)
      row.cell = max(width - framing, .zero) / CGFloat(still + row.whole)
      return row
    }
    let room = shown - KeyRowLayout.cutLeast
    let whole = max(Int(room.rounded(.down)), .zero)
    row.whole = min(whole, row.slots)
    row.cut = row.whole < row.slots ? min(max(shown - CGFloat(row.whole), .zero), KeyRowLayout.cutMost) : .zero
    let across = CGFloat(row.whole) + row.cut + CGFloat(still)
    if across > .zero {
      row.cell = max(width - framing, .zero) / across
    }
    return row
  }
}
