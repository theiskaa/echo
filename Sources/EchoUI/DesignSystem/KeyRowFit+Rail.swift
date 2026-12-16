import SwiftUI

extension KeyRowFit {
  /// How the rail's keys' card stands in the rail's room (``RailLines``), the height deciding, never the device. Its
  /// lines share the room as the row's cells share its width: a key's height each where they all fit so, else the room
  /// shared among them, never shorter than a row's cell is across. Where even that leaves too little room, the lines
  /// above More's scroll, as many whole as the room holds at that least, sharing it, so no key ever shows cut at the
  /// card's edge; More's line stays in view under them. Where not even one line and More's fit at that least, as at
  /// the largest text in a short room, the two share what there is, shorter than a cell, so More and the tools' card
  /// under them stay in the room.
  ///
  /// - Parameters:
  ///   - height: The rail's room for its keys: the keys' card and, under it, the tools' card.
  ///   - scaled: A key's height, as scaled.
  ///   - lines: How many lines stand above More's.
  ///   - pinned: Whether More's line stands under them.
  ///   - tools: Whether the tools' card stands under the keys' card.
  /// - Returns: The lines.
  static func rail(height: CGFloat, key scaled: CGFloat, lines: Int, pinned: Bool, tools: Bool) -> RailLines {
    let key = key(scaled)
    let least = cell(scaled)
    let still = pinned ? 1 : .zero
    let count = lines + still
    let toolsCard = tools ? key + KeyRowLayout.padding * 2 + RailLayout.spacing : .zero
    let room = max(height - toolsCard - KeyRowLayout.padding * 2, .zero)
    guard lines > .zero, CGFloat(count) * key > room else {
      return RailLines(line: key)
    }
    guard CGFloat(count) * least > room else {
      return RailLines(line: room / CGFloat(count))
    }
    let across = room / least
    let shown = Int(across.rounded(.down)) - still
    guard shown >= 1 else {
      // Not even one line and More's at a cell each: they share the room, the rest scrolling.
      return lines == 1 ? RailLines(line: room / CGFloat(count)) : RailLines(line: room / CGFloat(1 + still), shown: 1)
    }
    return RailLines(line: min(room / CGFloat(shown + still), key), shown: shown)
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
