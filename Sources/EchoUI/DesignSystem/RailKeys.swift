/// The keys row's keys as the rail beside the picture holds them (``StageStand``): the keys' card, every key of the
/// row's left card and middle, each cell with the shortcut key More swaps into its place (``RailCell``), in the row's
/// order, two to a line, room left for the longer of the two pages; then its last line, which stays in view where the
/// lines above it scroll, More and, beside it, All Keys while the shortcut keys show, so a swap never moves More and
/// All Keys never scrolls away; under it the tools' card, the arrows on the screen's edge side and any key placed
/// beside them toward the picture; and at the foot the on-screen keyboard's key in a circle of its own, as the row
/// places them (``KeyRowSide``). Pure.
enum RailKeys {
  /// The rail's cards and its circle.
  struct Cards: Equatable {
    /// The keys' card, line by line, two to a line, the last alone where the count is odd.
    var keys: [[RailCell]]
    /// The keys' card's last line, which stays in view: More, then All Keys on the shortcut keys' page; empty without
    /// More.
    var pinned: [RailCell]
    /// The tools' card, across.
    var tools: [KeyRowKey]
    /// The key in a circle of its own at the rail's foot, the on-screen keyboard's; nil without it.
    var circle: KeyRowKey?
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
    let pinsAllKeys = more && shortcuts.last == .allKeys
    let favorites = pinsAllKeys ? Array(shortcuts.dropLast()) : shortcuts
    let room = left.count + max(middle.count, favorites.count)
    let filled = { (keys: [KeyRowKey]) -> [KeyRowKey?] in
      keys + Array(repeating: nil, count: room - keys.count)
    }
    let keys = zip(filled(left + middle), filled(left + favorites))
      .map { RailCell(mine: $0, shortcut: $1) }
    let pinned =
      (more ? [RailCell(mine: .more, shortcut: .more)] : [])
      + (pinsAllKeys ? [RailCell(mine: nil, shortcut: .allKeys)] : [])
    let starts = stride(from: .zero, to: keys.count, by: RailLayout.columns)
    let lines = starts.map { start in
      Array(keys[start..<min(start + RailLayout.columns, keys.count)])
    }
    return Cards(
      keys: lines,
      pinned: pinned,
      tools: stand == .leading ? side.tools.reversed() : side.tools,
      circle: side.circle
    )
  }
}
