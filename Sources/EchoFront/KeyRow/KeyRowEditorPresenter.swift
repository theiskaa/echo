import EchoModel

/// Customize Keys as it shows: the left card's keys, the middle's and the favorites, each with the parts it can move
/// to, the left card's only while it has room; the right card's keys, which stay, and the arrows' switch; the keys in
/// no part, in the catalog's groups, the person's shortcuts last, and New Shortcut; and the Mac's commands, each on the
/// panel shown while ⌘ is held or not. Pure.
package enum KeyRowEditorPresenter {
  /// Customize Keys' state.
  ///
  /// - Parameter choice: The person's row and shortcuts.
  /// - Returns: What it draws.
  package static func state(_ choice: KeyRowChoice) -> KeyRowEditorState {
    let row = choice.row
    let rowOf = { (key: KeyRowKey) in Self.row(key, in: choice) }
    let right: [KeyRowKey] = [.more] + (row.arrows ? [.arrows] : []) + [.keyboard]
    return KeyRowEditorState(
      title: KeyRowEditorWords.title,
      yourKeys: KeyRowEditorWords.yourKeys,
      parts: KeyRowPart.allCases.map { part in
        KeyRowEditorState.Part(
          part: part,
          title: title(part),
          footnote: footnote(part),
          rows: part == .left
            ? KeyRowCapPresenter.left(row)
              .map { $0 == .talk ? staying($0, in: KeyRowEditorWords.left) : rowOf($0) }
            : row[part].map(rowOf),
          takesMore: KeyRowEditing.canTake(part, in: row)
        )
      },
      rightTitle: KeyRowEditorWords.right,
      right: right.map { staying($0, in: KeyRowEditorWords.right) },
      rightFootnote: KeyRowEditorWords.alwaysThere,
      arrows: SwitchRowState(title: KeyRowEditorWords.arrows, detail: nil, isOn: row.arrows),
      dragHint: KeyRowEditorWords.dragHint,
      addTitle: KeyRowEditorWords.add,
      groups: groups(choice),
      newShortcut: KeyRowEditorWords.newShortcut,
      words: KeyRowEditorState.Words(
        remove: KeyRowEditorWords.remove,
        moveUp: KeyRowEditorWords.moveUp,
        moveDown: KeyRowEditorWords.moveDown
      ),
      reset: KeyRowEditorWords.reset,
      resetQuestion: QuestionState(
        title: KeyRowEditorWords.resetQuestion,
        message: KeyRowEditorWords.resetMessage,
        confirm: KeyRowEditorWords.resetConfirm,
        cancel: KeyRowEditorWords.cancel
      ),
      commandsTitle: KeyRowEditorWords.commands,
      commands: KeyRowCommands.catalog.map { command in
        KeyRowEditorState.Command(
          item: KeyRowCapPresenter.commandItem(command),
          isOn: choice.panelCommands.contains(command)
        )
      },
      commandsFootnote: KeyRowEditorWords.commandsFootnote
    )
  }

  // A key that stays on its card: its face and name, with nowhere to go.
  private static func staying(_ key: KeyRowKey, in card: String) -> KeyRowEditorState.Row {
    let cap = KeyRowCapPresenter.cap(key, shortcuts: [])
    return KeyRowEditorState.Row(
      key: key,
      cap: cap,
      spoken: KeyRowEditorWords.spoken(cap.name, in: card),
      removable: false,
      places: []
    )
  }

  // A key as its row shows it: in its part, with the parts it moves to; in none, with the parts it is added to.
  private static func row(_ key: KeyRowKey, in choice: KeyRowChoice) -> KeyRowEditorState.Row {
    let row = choice.row
    let cap = KeyRowCapPresenter.cap(key, shortcuts: choice.shortcuts)
    let part = row.part(of: key)
    let words = part == nil ? KeyRowEditorWords.addTo : KeyRowEditorWords.moveTo
    let edit: String? = if case .shortcut = key { KeyRowEditorWords.editShortcut } else { nil }
    return KeyRowEditorState.Row(
      key: key,
      cap: cap,
      // Its place too, so VoiceOver says where a move took it.
      spoken: KeyRowEditing.step(key, by: 0, in: row)
        .map { KeyRowEditorWords.spoken(cap.name, in: title($0.part), at: $0.from + 1, of: row[$0.part].count) }
        ?? cap.name,
      movesUp: KeyRowEditing.step(key, by: -1, in: row) != nil,
      movesDown: KeyRowEditing.step(key, by: 1, in: row) != nil,
      removable: KeyRowEditing.canRemove(key, in: row),
      places: KeyRowPart.allCases
        .filter { $0 != part }
        .map {
          KeyRowEditorState.Place(title: words(title($0)), part: $0, isEnabled: KeyRowEditing.canTake($0, key, in: row))
        },
      edit: edit
    )
  }

  // The catalog's keys in no part, by group, then the person's shortcuts in none; a group with none is left out.
  private static func groups(_ choice: KeyRowChoice) -> [KeyRowEditorState.Group] {
    let placed = Set(choice.row.placed)
    let free = { (keys: [KeyRowKey]) in
      keys.filter { !placed.contains($0) }
        .map { row($0, in: choice) }
    }
    let catalog = KeyRowCatalog.groups.map { group, keys in
      KeyRowEditorState.Group(title: title(group), rows: free(keys))
    }
    let shortcuts = KeyRowEditorState.Group(
      title: KeyRowEditorWords.yourShortcuts,
      rows: free(choice.shortcuts.map { KeyRowKey.shortcut($0.id) })
    )
    let groups = catalog + [shortcuts]
    return groups.filter { !$0.rows.isEmpty }
  }

  private static func title(_ part: KeyRowPart) -> String {
    switch part {
    case .left: KeyRowEditorWords.left
    case .middle: KeyRowEditorWords.middle
    case .more: KeyRowEditorWords.more
    }
  }

  private static func footnote(_ part: KeyRowPart) -> String {
    switch part {
    case .left: KeyRowEditorWords.alwaysThere
    case .middle: KeyRowEditorWords.scrolls
    case .more: KeyRowEditorWords.behindMore
    }
  }

  private static func title(_ group: KeyRowCatalog.Group) -> String {
    switch group {
    case .keys: KeyRowEditorWords.keys
    case .modifiers: KeyRowEditorWords.modifiers
    case .moving: KeyRowEditorWords.moving
    case .functionKeys: KeyRowEditorWords.functionKeys
    case .commands: KeyRowEditorWords.commandKeys
    case .mac: KeyRowEditorWords.mac
    case .shortcuts: KeyRowEditorWords.yourShortcuts
    }
  }
}
