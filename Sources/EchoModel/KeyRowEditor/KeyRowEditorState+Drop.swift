extension KeyRowEditorState {
  /// What a key let go on a part does: in its own part it takes the place of the key it was let go on, which moves
  /// over, or goes to the part's end; from another part, or from the keys to add, it joins this one there.
  ///
  /// - Parameters:
  ///   - dragged: What the drag carried (``Row/dragged``).
  ///   - part: The part it was let go on.
  ///   - over: The key of that part it was let go on; nil for the part's end.
  /// - Returns: What to do; nil for text that is no key's.
  public func dropped(_ dragged: String, on part: KeyRowPart, over: KeyRowKey?) -> KeyRowEditorEvent? {
    guard let key = key(dragged) else {
      return nil
    }
    let keys = parts.first { $0.part == part }?
      .rows.map(\.key)
    guard let keys, let over, let from = keys.firstIndex(of: key), let to = keys.firstIndex(of: over), from < to else {
      return .move(key, to: part, before: over)
    }
    // A key to its right moves over to its left, so it stands before the one after that.
    return .move(key, to: part, before: keys.dropFirst(to + 1).first)
  }

  /// What a key dragged out of the row does: it leaves it.
  ///
  /// - Parameter dragged: What the drag carried (``Row/dragged``).
  /// - Returns: What to do; nil for text that is no key's.
  public func droppedOut(_ dragged: String) -> KeyRowEditorEvent? {
    key(dragged)
      .map(KeyRowEditorEvent.remove)
  }

  // The key a drag carried, among the parts' keys and those to add: other text dragged here is none.
  private func key(_ dragged: String) -> KeyRowKey? {
    (parts.flatMap(\.rows) + groups.flatMap(\.rows))
      .first { $0.dragged == dragged }?
      .key
  }
}
