import SwiftUI

/// How the panel of the Mac's commands lays out at the row's width in the room above it: its commands in balanced
/// lines of equal cells, as few lines as its cells allow, across a phone's row and no wider than its cells on a wide
/// one; how wide it stands; and whether it scrolls. Where its lines don't all fit in the room under its title they
/// scroll there, and where the room can't hold the title and a line, the title scrolls with them. While anything
/// scrolls only the part of a tile in sight is told to the row, so a finger sliding past the panel's top never chooses
/// a command scrolled out of it. Pure.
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

  /// The commands, line by line, in the person's order.
  var lines: [[CommandPanelState.Item]]
  /// A cell's width, every command's the same.
  var cell: CGFloat
  /// A line's height.
  var line: CGFloat
  /// What of the panel scrolls.
  var scrolling: Scrolling

  /// The panel's width inside its padding: its longest line's cells, which its title stands as wide as.
  var width: CGFloat {
    cell * CGFloat(lines.first?.count ?? .zero)
  }

  /// Lays the panel out.
  ///
  /// - Parameters:
  ///   - items: The commands, in order.
  ///   - width: The row's width.
  ///   - key: A key's height, as scaled.
  ///   - room: The most the panel may stand tall: the room above the row.
  ///   - title: The title's height, as it last laid out.
  init(_ items: [CommandPanelState.Item], width: CGFloat, key: CGFloat, room: CGFloat, title: CGFloat) {
    lines = Self.lines(items, cells: Self.columns(width: width, key: key))
    cell = Self.cell(width: width, key: key, lines: lines)
    line = Self.line(key: key)
    let scroll = Self.scroll(lines: lines.count, key: key, room: room, title: title)
    switch scroll {
    case nil:
      scrolling = .none
    case .some(let height) where height < line:
      scrolling = .all(max(room - KeyRowLayout.padding * 2, .zero))
    case .some(let height):
      scrolling = .lines(height)
    }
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

  /// How tall the lines stand where they don't all fit in the room above the row, as with many commands at a large
  /// text size: they scroll in what the room leaves under the title. Less than a line where the room can't hold the
  /// title and a line, when the title scrolls with them.
  ///
  /// - Parameters:
  ///   - lines: How many lines the panel has.
  ///   - key: A key's height, as scaled.
  ///   - room: The most the panel may stand tall.
  ///   - title: The title's height.
  /// - Returns: The lines' height while they scroll; nil where they all fit.
  static func scroll(lines: Int, key: CGFloat, room: CGFloat, title: CGFloat) -> CGFloat? {
    let line = line(key: key)
    let left = room - title - KeyRowLayout.padding * 2
    guard line * CGFloat(lines) > left else {
      return nil
    }
    return max(left, .zero)
  }

  /// The commands, line by line, in the person's order: as few lines as the cells allow, the commands shared among
  /// them so two lines differ by one at most, the longer first. Where a line holds three cells or more, no command
  /// stands alone; at two, an odd count leaves one.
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
  /// across it, never wider than the most a cell takes, nor narrower than a key's cell.
  ///
  /// - Parameters:
  ///   - width: The panel's room across, as the row's.
  ///   - key: A key's height, as scaled.
  ///   - lines: Its lines (``lines(_:cells:)``), the first as long as any.
  /// - Returns: The width.
  static func cell<Item>(width: CGFloat, key: CGFloat, lines: [[Item]]) -> CGFloat {
    let shared = (width - KeyRowLayout.padding * 2) / CGFloat(max(lines.first?.count ?? 1, 1))
    return max(min(shared, KeyRowFit.key(key) * KeyRowLayout.panelCellMost), KeyRowFit.cell(key))
  }
}
