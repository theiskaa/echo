/// The keys row's keys as the rail beside the picture holds them (``StageStand``): the keys' card, every key of the
/// row's left card and middle, each cell with the shortcut key More swaps into its place (``RailCell``), in the row's
/// order, two to a line, room left for the longer of the two pages; then its last line, which stays in view where the
/// lines above it scroll, More and, beside it, Actions on the person's page where the row holds it and All Keys while
/// the shortcut keys show, so a swap never moves More and All Keys never scrolls away; and under it the tools' card,
/// the keyboard's key on the screen's edge side and the arrows toward the picture, a circle where one stands alone, as
/// the row places them (``KeyRowSide``). The tools' card's two cells hold the keyboard's key and the arrows, so no cell
/// is free before the arrows for Actions, which the row stands there: on the rail it takes the free cell beside More,
/// over the arrows where the rail stands on the left, and costs the keys no line. Pure.
enum RailKeys {
  /// The rail's cards.
  struct Cards: Equatable {
    /// The keys' card, line by line, two to a line, the last alone where the count is odd.
    var keys: [[RailCell]]
    /// The keys' card's last line, which stays in view: More, then Actions on the person's page and All Keys on the
    /// shortcut keys' page; empty without More.
    var pinned: [RailCell]
    /// The tools' card, across.
    var tools: [KeyRowKey]
  }

  /// The cards for a row's keys.
  ///
  /// - Parameters:
  ///   - left: The row's left card's keys.
  ///   - middle: The row's middle's keys.
  ///   - shortcuts: The shortcut keys More swaps into the middle's place.
  ///   - right: The row's right side's keys.
  ///   - stand: Which side of the page the rail stands on.
  /// - Returns: The cards.
  static func cards(
    left: [KeyRowKey],
    middle: [KeyRowKey],
    shortcuts: [KeyRowKey] = [],
    right: [KeyRowKey],
    side stand: StageStand.Side
  ) -> Cards {
    let side = KeyRowSide(right)
    let more = !side.fixed.isEmpty
    let pinsActions = more && side.tools.contains(.palette)
    let tools = pinsActions ? side.tools.filter { $0 != .palette } : side.tools
    let pinsAllKeys = more && shortcuts.last == .allKeys
    let favorites = pinsAllKeys ? Array(shortcuts.dropLast()) : shortcuts
    let room = left.count + max(middle.count, favorites.count)
    let filled = { (keys: [KeyRowKey]) -> [KeyRowKey?] in
      keys + Array(repeating: nil, count: room - keys.count)
    }
    let keys = zip(filled(left + middle), filled(left + favorites))
      .map { RailCell(mine: $0, shortcut: $1) }
    let beside = RailCell(mine: pinsActions ? .palette : nil, shortcut: pinsAllKeys ? .allKeys : nil)
    let pinned =
      (more ? [RailCell(mine: .more, shortcut: .more)] : [])
      + (beside == RailCell() ? [] : [beside])
    let starts = stride(from: .zero, to: keys.count, by: RailLayout.columns)
    let lines = starts.map { start in
      Array(keys[start..<min(start + RailLayout.columns, keys.count)])
    }
    return Cards(
      keys: lines,
      pinned: pinned,
      tools: stand == .leading ? tools.reversed() : tools
    )
  }
}
