/// What a key does in the command palette, wherever it has the keys: Up and Down move the lit row, Return runs it, Esc
/// empties the field and then closes, ⌘K closes as it opened, and Tab stays. With the list in front, a letter, a digit
/// or a mark typed starts the search with it, and Delete takes the last letter typed. A held Up or Down keeps moving
/// the lit row at the system's key repeat, as any list does; no other key's repeat does anything here. Pure.
enum PaletteKeyRule {
  /// What a key does.
  ///
  /// - Parameters:
  ///   - key: The key pressed.
  ///   - inField: Whether the search field has the keys, which types its own letters and runs Return itself.
  ///   - query: What is typed now.
  /// - Returns: What the person did, in order; nil for a key the palette leaves to whatever has it.
  static func events(_ key: PaletteKey, inField: Bool, query: String) -> [PaletteEvent]? {
    if key.repeated, key.name != .up, key.name != .down {
      return nil
    }
    switch key.name {
    case .down:
      return [.step(1)]
    case .up:
      return [.step(-1)]
    case .escape:
      return [.escape]
    case .tab:
      return []
    case .enter:
      return inField ? nil : [.runChosen]
    case .delete:
      guard !inField, !query.isEmpty else {
        return nil
      }
      return [.query(String(query.dropLast())), .typing(true)]
    case .other:
      if key.command {
        return key.characters.lowercased() == closeKey && !key.controlOrOption ? [.close] : nil
      }
      guard !inField, !key.controlOrOption, let first = key.characters.first,
        first.isLetter || first.isNumber || first.isPunctuation || first.isSymbol
      else {
        return nil
      }
      return [.query(query + key.characters), .typing(true)]
    }
  }

  private static let closeKey = "k"
}
