import SwiftUI

extension KeyRowFit {
  /// How the rail's keys' card stands in the rail's room (``RailLines``), the height deciding, never the device. Its
  /// lines share the room as the row's cells share its width: a key's height each where they all fit so, else the room
  /// shared among them, never shorter than a row's cell is across. Where even that leaves too little room, the lines
  /// above More's scroll, as many whole as the room holds at that least, sharing it, so no key ever shows cut at the
  /// card's edge; More's line stays in view under them.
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
    let room = height - toolsCard - KeyRowLayout.padding * 2
    guard lines > .zero, CGFloat(count) * key > room else {
      return RailLines(line: key)
    }
    guard CGFloat(count) * least > room else {
      return RailLines(line: room / CGFloat(count))
    }
    let across = room / least
    let fits = max(Int(across.rounded(.down)), still + 1)
    let shown = fits - still
    // Too little room for even one line scrolling above More's: every line stands at the least, as tall as it must.
    guard shown < lines else {
      return RailLines(line: least)
    }
    return RailLines(line: max(min(room / CGFloat(shown + still), key), least), shown: shown)
  }
}
