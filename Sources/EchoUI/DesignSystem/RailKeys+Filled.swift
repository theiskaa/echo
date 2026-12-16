extension RailKeys.Cards {
  /// How many of the keys' card's lines, from the top, hold a key on a page: past them the page is the shorter.
  ///
  /// - Parameter swapped: Whether the page is the shortcut keys', else the person's.
  /// - Returns: How many.
  func filled(swapped: Bool) -> Int {
    let holds = keys.lastIndex { line in
      line.contains { cell in (swapped ? cell.shortcut : cell.mine) != nil }
    }
    return holds.map { $0 + 1 } ?? .zero
  }
}
