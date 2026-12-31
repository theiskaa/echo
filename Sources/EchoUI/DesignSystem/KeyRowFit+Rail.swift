import SwiftUI

extension KeyRowFit {
  /// How the keys' card stands in its rail's room (``RailLines``), the height deciding, never the device. Its lines
  /// share the room as the row's cells share its width: a key's height each where they all fit so, else the room
  /// shared among them, never shorter than a row's cell is across. Where even that leaves too little room, the lines
  /// scroll, as many whole as the room holds at that least, sharing it, so no key ever shows cut at the card's edge.
  /// Where not even one fits at that least, the one in view takes what there is.
  ///
  /// - Parameters:
  ///   - height: The rail's room for its keys' card.
  ///   - scaled: A key's height, as scaled.
  ///   - lines: How many lines the card has.
  /// - Returns: The lines.
  static func rail(height: CGFloat, key scaled: CGFloat, lines: Int) -> RailLines {
    let key = key(scaled)
    let least = cell(scaled)
    let room = max(height - KeyRowLayout.padding * 2, .zero)
    guard lines > .zero, CGFloat(lines) * key > room else {
      return RailLines(line: key)
    }
    guard lines > 1, CGFloat(lines) * least > room else {
      return RailLines(line: room / CGFloat(lines))
    }
    let across = room / least
    let shown = max(Int(across.rounded(.down)), 1)
    return RailLines(line: min(room / CGFloat(shown), key), shown: shown)
  }

  /// How tall each line of the tools' card stands in its rail's room: a key's height where they all fit so, else the
  /// room shared among them, as none of them scrolls.
  ///
  /// - Parameters:
  ///   - height: The rail's room for its tools' card.
  ///   - scaled: A key's height, as scaled.
  ///   - lines: How many lines the card has.
  /// - Returns: A line's height.
  static func tools(height: CGFloat, key scaled: CGFloat, lines: Int) -> CGFloat {
    let room = max(height - KeyRowLayout.padding * 2, .zero)
    return min(key(scaled), room / CGFloat(max(lines, 1)))
  }

  /// How far over its rail's foot the tools' card stands, so the two cards end on one line and their lines are level
  /// across the picture: what the keys' card leaves of its rail under it. Where the tools' own rail has no room for
  /// them so high, they stand level with the lines the keys would have further down it. None where the keys share their
  /// room or scroll in it, as their card ends at the foot itself then. The card's lines hold the longer of its two
  /// pages, so More's swap moves nothing of the tools, nor does a finger on a key or the arrows.
  ///
  /// - Parameters:
  ///   - height: The keys' rail's room for its card.
  ///   - scaled: A key's height, as scaled.
  ///   - lines: How many lines the keys' card has.
  ///   - spare: What the tools' card leaves of its own rail's room, the most it rises.
  /// - Returns: The distance.
  static func toolsRise(height: CGFloat, key scaled: CGFloat, lines: Int, spare: CGFloat) -> CGFloat {
    let key = key(scaled)
    guard rail(height: height, key: scaled, lines: lines) == RailLines(line: key) else {
      return .zero
    }
    let under = max(height - KeyRowLayout.padding * 2 - key * CGFloat(lines), .zero)
    return min(under > spare ? under.truncatingRemainder(dividingBy: key) : under, max(spare, .zero))
  }

  /// How large a rail's marks are drawn, of their size at the person's text size: whole, or in lines too short for that
  /// as much smaller as keeps ``Spacing/s`` between one and the next.
  ///
  /// - Parameters:
  ///   - key: A key's height.
  ///   - line: The line's height.
  /// - Returns: The share.
  static func marks(key: CGFloat, line: CGFloat) -> CGFloat {
    let mark = key * KeyRowLayout.glyphBox / KeyRowLayout.key
    return min(1, max(.zero, line - Spacing.s) / mark)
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
}
