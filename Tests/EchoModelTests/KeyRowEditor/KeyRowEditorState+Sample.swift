import EchoModel

extension KeyRowEditorState {
  /// Tab on the left, esc, ⌃ and ⌘ in the middle, home among the favorites, and to add, space and end, a group each.
  static func sample(leftTakes: Bool = true) -> KeyRowEditorState {
    let part = { (part: KeyRowPart, keys: [KeyRowKey]) in
      Part(
        part: part,
        title: "t",
        footnote: "f",
        rows: keys.map { Row.sample($0, in: part, leftTakes: leftTakes) },
        takesMore: part != .left || leftTakes
      )
    }
    let group = { (title: String, key: KeyRowKey) in
      Group(title: title, rows: [Row.sample(key, in: nil, leftTakes: leftTakes)])
    }
    return KeyRowEditorState(
      title: "t",
      yourKeys: "y",
      parts: [part(.left, [.tab]), part(.middle, [.escape, .control, .command]), part(.more, [.home])],
      rightTitle: "r",
      right: [Row.sample(.more, in: nil)],
      rightFootnote: "f",
      arrows: SwitchRowState(title: "a", detail: nil, isOn: true),
      dragHint: "d",
      addTitle: "a",
      groups: [group("Keys", .space), group("Moving", .end)],
      newShortcut: "n",
      words: Words(remove: "r", moveUp: "u", moveDown: "d"),
      reset: "r",
      resetQuestion: QuestionState(title: "t", message: "m", confirm: "c", cancel: "x")
    )
  }
}

extension KeyRowEditorState.Row {
  /// A key in a part, or in none, which can go to every other, the left one only while it takes it.
  static func sample(_ key: KeyRowKey, in part: KeyRowPart?, leftTakes: Bool = true) -> KeyRowEditorState.Row {
    KeyRowEditorState.Row(
      key: key,
      cap: KeyRowCap(key: key, face: .word("k"), name: "k"),
      spoken: "k",
      removable: part != nil,
      places: KeyRowPart.allCases
        .filter { $0 != part }
        .map { KeyRowEditorState.Place(title: "t", part: $0, isEnabled: $0 != .left || leftTakes) }
    )
  }
}
