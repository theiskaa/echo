extension KeyRowEditorState {
  /// What a key let go on a part does: in its own part it takes the place of the key it was let go on, which moves
  /// over, or goes to the part's end; from another part, or from the keys to add, it joins this one there.
  ///
  /// - Parameters:
  ///   - dragged: What the drag carried (``Row/dragged``).
  ///   - part: The part it was let go on.
  ///   - over: The key of that part it was let go on; nil for the part's end.
  /// - Returns: What to do; nil where it stands already, on a part with no room for it, and for text that is no key's.
  public func dropped(_ dragged: String, on part: KeyRowPart, over: KeyRowKey?) -> KeyRowEditorEvent? {
    guard let drag = lifted(dragged: dragged), let taking = parts.first(where: { $0.part == part }),
      makesRoom(taking, for: drag)
    else {
      return nil
    }
    let keys = taking.rows.map(\.key)
    // At its part's end the last key stands already.
    guard drag.key != over ?? keys.last else {
      return nil
    }
    guard let over, let from = keys.firstIndex(of: drag.key), let to = keys.firstIndex(of: over), from < to else {
      return .move(drag.key, to: part, before: over)
    }
    // A key to its right moves over to its left, so it stands before the one after that.
    return .move(drag.key, to: part, before: keys.dropFirst(to + 1).first)
  }

  /// What a key dragged out of the row does: it leaves it.
  ///
  /// - Parameter dragged: What the drag carried (``Row/dragged``).
  /// - Returns: What to do; nil for a key that stays on the row or isn't on it, and for text that is no key's.
  public func droppedOut(_ dragged: String) -> KeyRowEditorEvent? {
    parts.flatMap(\.rows)
      .first { $0.removable && $0.dragged == dragged }
      .map { .remove($0.key) }
  }

  /// A key being dragged over the row's keys, by what its drag carries, among the parts' keys and those to add.
  ///
  /// - Parameter dragged: What the drag carries (``Row/dragged``).
  /// - Returns: The drag; nil for text that is no key's.
  public func lifted(dragged: String) -> Drag? {
    (parts.flatMap(\.rows) + groups.flatMap(\.rows))
      .first { $0.dragged == dragged }
      .map { lifted($0.key, isOut: false) }
  }
}
