import SwiftUI

/// How the keys row stands at a width, the width deciding, never the device: three cards a gap apart, the left key's,
/// the keys' with More fixed at its end, and the tools', the arrows and the on-screen keyboard's key (``KeyRowSide``),
/// every key one cell wide, and a key standing alone on either side a circle as wide as the row is tall; together and
/// centred where they fit, else across the whole width with the middle scrolling, never squeezed. The middle takes room
/// for the longer of its two pages, the person's keys and the shortcut keys More swaps in, so a swap moves nothing
/// round it. Pure.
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
    /// How much wider a tool's cell is than a key's (``KeyRowLayout/toolExtra``): none for a lone tool, a circle, at
    /// the largest keys, or where the extra would make a row that fits whole scroll.
    var toolExtra: CGFloat = 0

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
      let cards = [(left.count, leftCell), (middleCells, cell), (right.count, toolCell)]
        .filter { $0.0 > .zero }
        .map { KeyRowFit.card($0.0, cell: $0.1) }
      let gaps = CGFloat(max(cards.count - 1, .zero)) * KeyRowLayout.cardGap
      return cards.reduce(gaps, +)
    }

    /// A left key's cell across: a cell, as every key's, or, for a key standing alone there, as Actions does on an
    /// iPhone, as wide as a key is tall, so its card is a circle as tall as the row.
    var leftCell: CGFloat {
      leftLone ? key : cell
    }

    /// A tool's cell across: a little wider than a key's (``KeyRowLayout/toolExtra``), or, for a tool standing alone,
    /// as wide as a key is tall, so its card is a circle as tall as the row.
    var toolCell: CGFloat {
      lone ? key : cell + toolExtra
    }

    // What the tools' card takes across beyond the cells it shares the room in: a lone tool's whole circle, or each
    // tool's extra width.
    fileprivate var toolsBeyond: CGFloat {
      lone ? key : CGFloat(right.count) * toolExtra
    }

    // Whether the left card holds one key alone, a circle that takes no share of the room.
    fileprivate var leftLone: Bool {
      left.count == 1
    }

    // Whether the tools' card holds one tool alone, a circle that takes no share of the room.
    fileprivate var lone: Bool {
      right.count == 1
    }

    // How many cells the row takes across, the middle at its longer page, those that share the room left over.
    fileprivate var cells: Int {
      (leftLone ? .zero : left.count) + middleCells + (lone ? .zero : right.count)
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
    if row.key < KeyRowLayout.keyMost, row.right.count > 1 {
      row.toolExtra = row.key * KeyRowLayout.toolExtra / KeyRowLayout.key
    }
    // The tools grow only where every key still shows: where they would make the row scroll, they keep a key's cell.
    var snug = row
    snug.toolExtra = .zero
    if row.span(in: .infinity) > width, snug.span(in: .infinity) <= width {
      row = snug
    }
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
      .reduce(KeyRowLayout.padding * 2 + row.toolsBeyond + (row.leftLone ? row.key : .zero), +)
    let still = [row.leftLone ? .zero : row.left.count, row.lone ? .zero : row.right.count]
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
