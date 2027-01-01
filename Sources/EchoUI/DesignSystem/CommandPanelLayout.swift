import SwiftUI

/// How the panel of the Mac's commands lays out at the row's width in the room above it: each group of its
/// commands in balanced lines of equal cells, as few lines as its cells allow, across a phone's row and no wider than
/// its cells on a wide one, a rule between two groups; one command on a line of its own at the foot, where there is
/// one; how wide it stands; and whether it scrolls. Where its lines don't all fit in the room under its title they
/// scroll there, and where the room can't hold the title and a line, the title scrolls with them. While anything
/// scrolls only the part of a tile in sight is told to the row, so a finger sliding past the panel's top never chooses
/// a command scrolled out of it. Where it all but covers the trackpad it stands on, its lines share what is left, so no
/// strip of the pad shows over it. Pure.
struct CommandPanelLayout: Equatable {
  /// What of the panel scrolls.
  enum Scrolling: Equatable {
    /// Nothing: every line stands under the title.
    case none
    /// The lines, this tall, under the title.
    case lines(CGFloat)
    /// The title and the lines together, this tall, as the room can't hold the title and a line.
    case all(CGFloat)
  }

  /// The commands, group by group and line by line, in their order.
  var groups: [[[CommandPanelState.Item]]]
  /// A cell's width, every command's the same.
  var cell: CGFloat
  /// A line's height.
  var line: CGFloat
  /// The height of the line at the foot that holds one command alone; nil where there is none.
  var last: CGFloat?
  /// The panel's width inside its padding: its longest line's cells, which its title and rules stand as wide as.
  var width: CGFloat
  /// What of the panel scrolls.
  var scrolling: Scrolling

  /// Lays the panel out.
  ///
  /// - Parameters:
  ///   - groups: The commands, group by group, in order.
  ///   - last: Whether a command stands on a line of its own at the foot.
  ///   - width: The row's width.
  ///   - key: A key's height, as scaled.
  ///   - room: The most the panel may stand tall: the room above the row.
  ///   - title: The title's height.
  ///   - least: How tall it stands to cover the pad under it; zero for none.
  init(
    _ groups: [[CommandPanelState.Item]],
    last: Bool = false,
    width: CGFloat,
    key: CGFloat,
    room: CGFloat,
    title: CGFloat,
    least: CGFloat = .zero
  ) {
    let columns = Self.columns(width: width, key: key)
    self.groups = groups.map { Self.lines($0, cells: columns) }
    let firsts = self.groups.compactMap { $0.first?.count }
    let longest = firsts.max() ?? .zero
    // A line of its own holds a symbol, a name and its keys side by side, so it needs a few cells' width.
    let across = last ? max(longest, min(columns, KeyRowLayout.panelLastCells)) : longest
    // One column has all the room there is, for the title over it.
    cell =
      columns == 1
      ? max(width - KeyRowLayout.padding * 2, KeyRowFit.cell(key))
      : Self.cell(width: width, key: key, across: across)
    self.width = cell * CGFloat(across)
    line = Self.line(key: key)
    self.last = last ? KeyRowFit.key(key) : nil
    let height = Self.height(lines: self.groups.map(\.count), last: last, key: key)
    let scroll = Self.scroll(height: height, room: room, title: title)
    switch scroll {
    case nil:
      scrolling = .none
    case .some(let height) where height < line:
      scrolling = .all(max(room - KeyRowLayout.padding * 2, .zero))
    case .some(let height):
      scrolling = .lines(height)
    }
    // Less than a key: a taller rest is a pad in plain sight, whose card keeps its own height.
    let rest = min(least, room) - height - title - KeyRowLayout.padding * 2
    let lines = self.groups.reduce(last ? 1 : .zero) { $0 + $1.count }
    if scrolling == .none, lines > .zero, rest > .zero, rest < KeyRowFit.key(key) {
      let share = rest / CGFloat(lines)
      line += share
      self.last = self.last.map { $0 + share }
    }
  }

  /// Whether a rule stands between the groups and the line at the foot.
  var ruleBeforeLast: Bool {
    last != nil && !groups.isEmpty
  }

  /// Where each tile stands as told to the row: all of each while nothing scrolls; while something does, the part of
  /// each in sight, none for a tile scrolled out of it, and none at all until where the scrolling part shows is known.
  ///
  /// - Parameters:
  ///   - tiles: Where each tile stands in the row's room, as they last laid out.
  ///   - inSight: Where the scrolling part shows in the row's room; nil until it is known.
  /// - Returns: The tiles told.
  func told(_ tiles: [MacCommand: CGRect], inSight: CGRect?) -> [MacCommand: CGRect] {
    guard scrolling != .none else {
      return tiles
    }
    guard let inSight else {
      return [:]
    }
    return tiles.compactMapValues { frame in
      let part = frame.intersection(inSight)
      return part.isEmpty ? nil : part
    }
  }

  /// How many cells across a line holds at the row's width: as many of the least as fit, one at least and
  /// ``KeyRowLayout/panelColumnsMost`` at most.
  ///
  /// - Parameters:
  ///   - width: The panel's room across, as the row's.
  ///   - key: A key's height, as scaled.
  /// - Returns: How many.
  static func columns(width: CGFloat, key: CGFloat) -> Int {
    let fits = (width - KeyRowLayout.padding * 2) / (KeyRowFit.key(key) * KeyRowLayout.panelCellLeast)
    return min(max(1, Int(fits.rounded(.down))), KeyRowLayout.panelColumnsMost)
  }

  /// A line's height: a symbol over a name over its keys.
  ///
  /// - Parameter key: A key's height, as scaled.
  /// - Returns: Its height.
  static func line(key: CGFloat) -> CGFloat {
    KeyRowFit.key(key) * KeyRowLayout.panelLine
  }

  /// How tall the groups' lines, the rules between them and the last line stand together.
  ///
  /// - Parameters:
  ///   - lines: How many lines each group has.
  ///   - last: Whether a command stands on a line of its own at the foot.
  ///   - key: A key's height, as scaled.
  /// - Returns: Their height.
  static func height(lines: [Int], last: Bool, key: CGFloat) -> CGFloat {
    let rules = max(lines.count + (last ? 1 : .zero) - 1, .zero)
    return line(key: key) * CGFloat(lines.reduce(.zero, +))
      + KeyRowLayout.panelRule * CGFloat(rules)
      + (last ? KeyRowFit.key(key) : .zero)
  }

  /// How tall the panel stands in all the room it needs.
  ///
  /// - Parameters:
  ///   - panel: The panel.
  ///   - width: The row's width.
  ///   - key: A key's height, as scaled.
  /// - Returns: Its height.
  static func tall(_ panel: CommandPanelState, width: CGFloat, key: CGFloat) -> CGFloat {
    let cells = columns(width: width, key: key)
    let lines = panel.groups.map { Self.lines($0, cells: cells).count }
    return height(lines: lines, last: panel.last != nil, key: key) + WindowCardLayout.title(key: key)
      + KeyRowLayout.padding * 2
  }

  /// How tall the lines stand where they don't all fit in the room above the row, as with many commands at a large
  /// text size: they scroll in what the room leaves under the title. Less than a line where the room can't hold the
  /// title and a line, when the title scrolls with them.
  ///
  /// - Parameters:
  ///   - height: How tall the lines stand together.
  ///   - room: The most the panel may stand tall.
  ///   - title: The title's height.
  /// - Returns: The lines' height while they scroll; nil where they all fit.
  static func scroll(height: CGFloat, room: CGFloat, title: CGFloat) -> CGFloat? {
    let left = room - title - KeyRowLayout.padding * 2
    guard height > left else {
      return nil
    }
    return max(left, .zero)
  }

  /// A group's commands, line by line, in their order: as few lines as the cells allow, the commands shared
  /// among them so two lines differ by one at most, the longer first. Where a line holds three cells or more, no
  /// command stands alone; at two, an odd count leaves one.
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

  /// A cell's width: the room inside the panel's padding shared by its longest line's cells, so on a phone they spread
  /// across it, the most a cell takes where they would spread too far, and never narrower than a key's cell.
  ///
  /// - Parameters:
  ///   - width: The panel's room across, as the row's.
  ///   - key: A key's height, as scaled.
  ///   - across: How many cells its longest line holds.
  /// - Returns: The width.
  static func cell(width: CGFloat, key: CGFloat, across: Int) -> CGFloat {
    let shared = (width - KeyRowLayout.padding * 2) / CGFloat(max(across, 1))
    let key = KeyRowFit.key(key)
    let spreads = shared > key * KeyRowLayout.panelCellShared
    return max(spreads ? key * KeyRowLayout.panelCellMost : shared, KeyRowFit.cell(key))
  }
}
