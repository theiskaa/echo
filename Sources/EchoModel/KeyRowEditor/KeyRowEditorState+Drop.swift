import Foundation

extension KeyRowEditorState {
  /// What a key let go on a part does: in its own part it takes the place of the key it was let go on, which moves
  /// over, or goes to the part's end; from another part, or from the keys to add, it joins this one there, where the
  /// part takes it. Let go on itself, or last on its own part's end, or on a part with no room, it does nothing.
  ///
  /// - Parameters:
  ///   - dragged: What the drag carried (``Row/dragged``).
  ///   - part: The part it was let go on.
  ///   - before: The key of that part it was let go on; nil for the part's end.
  /// - Returns: What to do, in order.
  public func dropped(_ dragged: String, on part: KeyRowPart, before: KeyRowKey?) -> [KeyRowEditorEvent] {
    guard let row = row(dragged), let rows = parts.first(where: { $0.part == part })?.rows else {
      return []
    }
    let place = before.flatMap { key in rows.firstIndex { $0.key == key } }
    if let from = rows.firstIndex(where: { $0.key == row.key }) {
      // A move is told by where the key stands before it leaves: past a key to its right is one further on.
      let to = place.map { $0 > from ? $0 + 1 : $0 } ?? rows.count
      return to == from || to == from + 1 ? [] : [.reorder(part, IndexSet(integer: from), to)]
    }
    guard row.places.contains(where: { $0.part == part && $0.isEnabled }) else {
      return []
    }
    return [.place(row.key, part)] + (place.map { [.reorder(part, IndexSet(integer: rows.count), $0)] } ?? [])
  }

  /// What a key dragged out of the row does: a key of a part leaves it, where it can; a key to add stays there.
  ///
  /// - Parameter dragged: What the drag carried (``Row/dragged``).
  /// - Returns: What to do.
  public func droppedOut(_ dragged: String) -> [KeyRowEditorEvent] {
    let placed = parts.flatMap(\.rows)
      .first { $0.dragged == dragged && $0.removable }
    return placed.map { [.remove($0.key)] } ?? []
  }

  /// Whether a drag carried one of this page's keys, of a part or to add: other text dragged here is none.
  ///
  /// - Parameter dragged: What the drag carried.
  /// - Returns: Whether it is a key's.
  public func holds(_ dragged: String) -> Bool {
    row(dragged) != nil
  }

  // The key a drag carried, among the parts' keys and those to add.
  private func row(_ dragged: String) -> Row? {
    (parts.compactMap(\.lead) + parts.flatMap(\.rows) + groups.flatMap(\.rows))
      .first { $0.dragged == dragged }
  }
}
