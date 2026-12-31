/// The keys row's keys as the two rails beside the picture hold them (``StageStand``). The keys' card, down the keys'
/// rail: every key of the row's left card and middle, a key to a line, each cell with the shortcut key More swaps into
/// its place (``RailCell``), in the row's order, room left for the longer of the two pages. The tools' card, at the
/// foot of the tools' rail under the other thumb, top to bottom: Actions on the person's page where the row holds it
/// and All Keys while the shortcut keys show, the microphone, the keys of the person's own with the tools, as in full
/// screen, More, the arrows, and the keyboard's key at the foot, so a swap never moves More and none of them scrolls
/// away. Pure.
enum RailKeys {
  /// The rails' cards.
  struct Cards: Equatable {
    /// The keys' card, a cell to a line.
    var keys: [RailCell]
    /// The tools' card, a cell to a line.
    var tools: [RailCell]
  }

  /// The cards for a row's keys.
  ///
  /// - Parameter row: The row's keys, card by card.
  /// - Returns: The cards.
  static func cards(_ row: KeyRowCards) -> Cards {
    let more = row.right.contains(.more)
    let pinsActions = more && (row.left.first == .palette || row.right.contains(.palette))
    let pinsTalk = more && row.left.contains(.talk)
    let left = row.left.filter { !(pinsActions && $0 == .palette || pinsTalk && $0 == .talk) }
    let tools = row.right.filter { !(pinsActions && $0 == .palette) }
    let pinsAllKeys = more && row.shortcuts.last == .allKeys
    let favorites = pinsAllKeys ? Array(row.shortcuts.dropLast()) : row.shortcuts
    let room = left.count + max(row.middle.count, favorites.count)
    let filled = { (keys: [KeyRowKey]) -> [KeyRowKey?] in
      keys + Array(repeating: nil, count: room - keys.count)
    }
    let keys = zip(filled(left + row.middle), filled(left + favorites))
      .map { RailCell(mine: $0, shortcut: $1) }
    let swapped = RailCell(mine: pinsActions ? .palette : nil, shortcut: pinsAllKeys ? .allKeys : nil)
    let still = (pinsTalk ? [KeyRowKey.talk] : []) + tools
    return Cards(
      keys: keys,
      tools: (swapped == RailCell() ? [] : [swapped]) + still.map { RailCell(mine: $0, shortcut: $0) }
    )
  }
}
