import SwiftUI

/// How the keys row stands at a width, the width deciding, never the device: three cards a gap apart, the left key's,
/// the keys' with More fixed at its end, and the tools', the arrows and the on-screen keyboard's key (``KeyRowSide``),
/// every key one cell wide but on a middle's page with room to spare (``Layout/pageCell(swapped:)``), and a key
/// standing alone on either side a circle as wide as the row is tall; together and centred where they fit, else across
/// the whole width with the middle scrolling, the cells never narrower than a key's circle stands clear in. The middle
/// takes room for the longer of its two pages, the person's keys and the shortcut keys More swaps in, so a swap moves
/// nothing round it. Where larger text would hide two or more of the person's keys the middle stands on a line of its
/// own over the side cards, where the row may take two. Pure.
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
    /// A key's cell across, every key's the same but on a middle's page with room to spare
    /// (``pageCell(swapped:)``).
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
    /// How many of the middle's keys show, where they don't all.
    var whole = 0
    /// How much wider a cell of the two side cards is than a key's (``KeyRowLayout/toolExtra``), the same on both, so
    /// two keys on the left stand as wide as the two tools: none beside a lone tool, a circle, at the largest keys, or
    /// where the extra would make a row that fits whole scroll.
    var toolExtra: CGFloat = 0
    /// Whether the middle stands on a line of its own, over the side cards at the row's two ends.
    var stacked = false

    /// How tall the row stands, its one line or its two.
    var height: CGFloat {
      let line = KeyRowFit.height(key: key)
      return stacked ? line * 2 + KeyRowLayout.cardGap : line
    }

    /// Whether every one of the person's keys shows, so their page never scrolls though the shortcut keys' may.
    var showsPersonsKeys: Bool {
      personsShown == left.count + middle.count
    }

    // How many of the person's keys show, the left card's with them, as they may join the middle.
    fileprivate var personsShown: Int {
      left.count + (scrolls ? min(whole, middle.count) : middle.count)
    }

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

    /// A key's cell across on a page of the middle that shows every one of its keys: a page with fewer keys than the
    /// middle has room for spreads them over it, so no gap stands before More; a page of few keys spreads them no
    /// further than ``KeyRowLayout/spreadMost`` times a cell, so they stay one group. A page that scrolls keeps the
    /// row's cell.
    ///
    /// - Parameter swapped: Whether the shortcut keys stand in the middle.
    /// - Returns: The cell.
    func pageCell(swapped: Bool) -> CGFloat {
      let count = CGFloat(max(page(swapped: swapped).count, 1))
      let room = CGFloat(scrolls ? whole : slots)
      return cell * min(max(room / count, 1), KeyRowLayout.spreadMost)
    }

    /// How far a page of the middle that stands still is drawn off its place: where More stands at its end, its first
    /// key as far in from the card's start as More is from its end, so its last key is as far from More as from the key
    /// before it, however wide its keys spread.
    ///
    /// - Parameter swapped: Whether the shortcut keys stand in the middle.
    /// - Returns: The distance, toward the row's start, so never above zero.
    func pageShift(swapped: Bool) -> CGFloat {
      fixed.isEmpty ? .zero : (cell - pageCell(swapped: swapped)) / 2
    }

    /// Whether every shortcut key shows, so their page never scrolls though the person's may.
    var showsShortcuts: Bool {
      !scrolls || page(swapped: true).count <= whole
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

    /// The room the shortcut keys' page's scrolling keys take: the middle's, but for the cells of the keys pinned at
    /// its end.
    var shortcutsRoom: Layout {
      var room = self
      room.whole -= pinnedShortcuts.count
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
      guard !scrolls, !stacked else {
        return width
      }
      let cards = cardWidths
      let gaps = CGFloat(max(cards.count - 1, .zero)) * KeyRowLayout.cardGap
      return cards.reduce(gaps, +)
    }

    /// How wide each of the row's cards is where they fit, in the order they stand, those with no key left out.
    var cardWidths: [CGFloat] {
      [(left.count, leftCell), (middleCells, cell), (right.count, toolCell)]
        .filter { $0.0 > .zero }
        .map { KeyRowFit.card($0.0, cell: $0.1) }
    }

    /// A left key's cell across: as a tool's, so the two side cards stand alike, or, for a key standing alone there, as
    /// wide as a key is tall, so its card is a circle as tall as the row.
    var leftCell: CGFloat {
      leftLone ? key : cell + toolExtra
    }

    /// A tool's cell across: a little wider than a key's (``KeyRowLayout/toolExtra``), or, for a tool standing alone,
    /// as wide as a key is tall, so its card is a circle as tall as the row.
    var toolCell: CGFloat {
      lone ? key : cell + toolExtra
    }

    // What the side cards take across beyond the cells they share the room in: a lone key's whole circle, or each
    // key's extra width.
    fileprivate var sidesBeyond: CGFloat {
      (leftLone ? key : CGFloat(left.count) * toolExtra) + (lone ? key : CGFloat(right.count) * toolExtra)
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
  /// where they don't fit, the middle takes the room the side cards leave it and shows whole keys only, as many as its
  /// cells narrowed to their least leave room for (``KeyRowLayout/cellLeast``), the rest a scroll away. Where the
  /// middle would show fewer than two keys, the left card's keys join it in the person's order. Where the row may take
  /// two lines and larger text would hide two or more of the keys the default size shows, the middle takes the first
  /// line to itself.
  ///
  /// - Parameters:
  ///   - width: The row's width.
  ///   - scaled: A key's height, as scaled.
  ///   - left: The left card's keys.
  ///   - middle: The middle's keys, in order.
  ///   - right: The right side's keys, More and the tools, each placed as ``KeyRowSide`` says.
  ///   - shortcuts: The shortcut keys More swaps into the middle, which it takes room for too.
  ///   - stacks: Whether the row may take two lines, as under a picture with no keyboard up.
  /// - Returns: The layout.
  static func layout(
    width: CGFloat,
    key scaled: CGFloat,
    left: [KeyRowKey],
    middle: [KeyRowKey],
    right: [KeyRowKey],
    shortcuts: [KeyRowKey] = [],
    stacks: Bool = false
  ) -> Layout {
    // The row on one line, `left` and `right` on it beside the middle.
    func beside(key: CGFloat, left: [KeyRowKey], right: [KeyRowKey]) -> Layout {
      line(width: width, key: key, left: left, middle: middle, right: right, shortcuts: shortcuts)
    }
    let one = beside(key: scaled, left: left, right: right)
    let usual = beside(key: KeyRowLayout.key, left: left, right: right)
    guard stacks, one.key > KeyRowLayout.key, usual.personsShown - one.personsShown >= 2 else {
      return one
    }
    var two = beside(key: scaled, left: [], right: one.fixed)
    two.stacked = true
    two.left = left
    two.right = one.right
    two.toolExtra = toolExtra(one.right, key: one.key)
    // The line is the keys' alone, so they fill it however few.
    two.cell = two.scrolls ? two.cell : (width - KeyRowLayout.padding * 2) / CGFloat(two.middleCells)
    return two.personsShown > one.personsShown ? two : one
  }

  // The row on one line.
  private static func line(
    width: CGFloat,
    key scaled: CGFloat,
    left: [KeyRowKey],
    middle: [KeyRowKey],
    right: [KeyRowKey],
    shortcuts: [KeyRowKey]
  ) -> Layout {
    let side = KeyRowSide(right)
    var row = Layout(left: left, middle: middle, right: side.tools, key: key(scaled), cell: cell(scaled))
    row.shortcuts = shortcuts
    row.fixed = side.fixed
    row.toolExtra = toolExtra(row.right, key: row.key)
    // The side cards grow only where that hides no key: where it would, they keep a key's cell.
    var snug = row
    snug.toolExtra = .zero
    if row.span(in: .infinity) > width, snug.span(in: .infinity) <= width {
      row = snug
    }
    let needed = row.span(in: .infinity)
    if needed <= width {
      return spread(row, spare: width - needed)
    }
    var three = across(row, width: width)
    let snugThree = across(snug, width: width)
    if snugThree.whole > three.whole {
      row = snug
      three = snugThree
    }
    if !left.isEmpty, three.whole >= 2 {
      return three
    }
    var two = row
    two.left = []
    two.middle = left + middle
    two.joined = left
    return across(two, width: width)
  }

  // How much wider a side card's cell is than a key's: none beside a tool alone, whose card is a circle, nor at the
  // largest keys.
  private static func toolExtra(_ tools: [KeyRowKey], key: CGFloat) -> CGFloat {
    guard key < KeyRowLayout.keyMost, tools.count > 1 else {
      return .zero
    }
    return key * KeyRowLayout.toolExtra / KeyRowLayout.key
  }

  /// The row's layout for its keys card by card (``layout(width:key:left:middle:right:shortcuts:stacks:)``).
  ///
  /// - Parameters:
  ///   - width: The row's width.
  ///   - scaled: A key's height, as scaled.
  ///   - cards: The row's keys, card by card.
  ///   - stacks: Whether the row may take two lines.
  /// - Returns: The layout.
  static func layout(width: CGFloat, key scaled: CGFloat, cards: KeyRowCards, stacks: Bool = false) -> Layout {
    layout(
      width: width,
      key: scaled,
      left: cards.left,
      middle: cards.middle,
      right: cards.right,
      shortcuts: cards.shortcuts,
      stacks: stacks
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

  // The row across its whole width, the middle taking what the side cards and More leave it, and showing whole keys
  // only, as many as leave every cell its least; the cells share the room alike, so the cards stand one gap apart.
  private static func across(_ row: Layout, width: CGFloat) -> Layout {
    var row = row
    let sides = [row.left, row.right]
      .filter { !$0.isEmpty }
    let framing =
      sides.map { card($0.count, cell: .zero) + KeyRowLayout.cardGap }
      .reduce(KeyRowLayout.padding * 2 + row.sidesBeyond, +)
    let still = [row.leftLone ? .zero : row.left.count, row.lone ? .zero : row.right.count]
      .reduce(row.fixed.count, +)
    let room = max(width - framing, .zero)
    let least = row.key * KeyRowLayout.cellLeast / KeyRowLayout.key
    // A row exactly as wide as its least cells fits, whatever the last bit of the division says.
    let cells = Int(room / least + 0.001)
    row.whole = min(max(cells - still, 1), row.slots)
    row.scrolls = row.whole < row.slots
    row.cell = room / CGFloat(max(still + row.whole, 1))
    return row
  }
}
