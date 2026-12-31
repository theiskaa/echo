import EchoModel

/// Customize Keys as it shows, for the keys row and for full screen's two sides: the keys in each part, each with the
/// parts it can move to, the left card's or the tools' side only while it has room; the keys that stay, and the arrows'
/// switch; the keys in no part, in the catalog's groups, the person's shortcuts last, and New Shortcut; and for the row
/// the Mac's commands, each on the panel shown while ⌘ is held or not. Pure.
package enum KeyRowEditorPresenter {
  /// Customize Keys' state for the keys row.
  ///
  /// - Parameter choice: The person's row and shortcuts.
  /// - Returns: What it draws.
  package static func state(_ choice: KeyRowChoice) -> KeyRowEditorState {
    let keys = Keys(choice: choice, place: .row, parts: KeyRowPart.allCases, title: title)
    var state = state(keys, title: KeyRowEditorWords.yourKeys, footnote: footnote)
    state.rightTitle = KeyRowEditorWords.right
    state.right = stays(choice.row, in: KeyRowEditorWords.right)
    state.rightFootnote = KeyRowEditorWords.alwaysThere
    state.commandsTitle = KeyRowEditorWords.commands
    state.commands = KeyRowCommands.catalog.map { command in
      KeyRowEditorState.Command(
        item: KeyRowCapPresenter.commandItem(command),
        isOn: choice.panelCommands.contains(command)
      )
    }
    state.commandsFootnote = KeyRowEditorWords.commandsFootnote
    return state
  }

  /// Customize Keys' state for full screen, a part to a side, the left one first, the tools' side ending with the tools
  /// that stay.
  ///
  /// - Parameters:
  ///   - choice: The person's keys and shortcuts.
  ///   - tools: The side Actions and the tools stand at.
  /// - Returns: What it draws.
  package static func sides(_ choice: KeyRowChoice, tools: StageStand.Side) -> KeyRowEditorState {
    let parts: [KeyRowPart] = tools == .leading ? [.left, .middle] : [.middle, .left]
    let title = { (part: KeyRowPart) in
      part == parts.first ? KeyRowEditorWords.left : KeyRowEditorWords.right
    }
    let keys = Keys(choice: choice, place: .sides, parts: parts, title: title)
    var state = state(keys, title: KeyRowEditorWords.inFullScreen) { part in
      part == .left ? KeyRowEditorWords.alwaysThere : KeyRowEditorWords.scrollsDown
    }
    state.sideBySide = true
    for index in state.parts.indices where state.parts[index].part == .left {
      state.parts[index].stays = stays(choice.row(at: .sides), in: title(.left))
    }
    state.resetQuestion.title = KeyRowEditorWords.resetSidesQuestion
    state.resetQuestion.message = KeyRowEditorWords.resetSidesMessage
    return state
  }

  // The page with these keys on it, under this title and with what each part is.
  private static func state(
    _ keys: Keys,
    title: String,
    footnote: (KeyRowPart) -> String
  ) -> KeyRowEditorState {
    KeyRowEditorState(
      title: KeyRowEditorWords.title,
      yourKeys: title,
      parts: keys.parts.map { part in
        KeyRowEditorState.Part(
          part: part,
          title: keys.title(part),
          footnote: footnote(part),
          rows: part == .left
            ? KeyRowCapPresenter.left(keys.row)
              .map { $0 == .talk ? staying($0, in: keys.title(.left)) : keys.shown($0) }
            : keys.row[part].map(keys.shown),
          takesMore: KeyRowEditing.canTake(part, in: keys.row)
        )
      },
      arrows: SwitchRowState(title: KeyRowEditorWords.arrows, detail: nil, isOn: keys.row.arrows),
      dragHint: KeyRowEditorWords.dragHint,
      addTitle: KeyRowEditorWords.add,
      groups: groups(keys),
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
      )
    )
  }

  // The keys that stay with the tools: More, the arrows unless hidden, and the keyboard's key.
  private static func stays(_ row: KeyRowArrangement, in card: String) -> [KeyRowEditorState.Row] {
    let keys: [KeyRowKey] = [.more] + (row.arrows ? [.arrows] : []) + [.keyboard]
    return keys.map { staying($0, in: card) }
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

  // The keys being arranged: where they stand, the parts there in their order, and each part's name.
  private struct Keys {
    let choice: KeyRowChoice
    let place: KeysPlace
    let row: KeyRowArrangement
    let parts: [KeyRowPart]
    let title: (KeyRowPart) -> String

    init(choice: KeyRowChoice, place: KeysPlace, parts: [KeyRowPart], title: @escaping (KeyRowPart) -> String) {
      self.choice = choice
      self.place = place
      self.row = choice.row(at: place)
      self.parts = parts
      self.title = title
    }

    // A key as its row shows it: in its part, with the parts it moves to; in none, with the parts it is added to.
    func shown(_ key: KeyRowKey) -> KeyRowEditorState.Row {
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
        movesUp: KeyRowEditing.step(key, by: -1, in: row, at: place) != nil,
        movesDown: KeyRowEditing.step(key, by: 1, in: row, at: place) != nil,
        removable: KeyRowEditing.canRemove(key, in: row),
        places: parts.filter { $0 != part }
          .map {
            KeyRowEditorState.Place(
              title: words(title($0)),
              part: $0,
              isEnabled: KeyRowEditing.canTake($0, key, in: row)
            )
          },
        edit: edit
      )
    }
  }

  // The catalog's keys in no part, by group, then the person's shortcuts in none; a group with none is left out.
  private static func groups(_ keys: Keys) -> [KeyRowEditorState.Group] {
    let placed = Set(keys.row.placed)
    let free = { (listed: [KeyRowKey]) in
      listed.filter { !placed.contains($0) }
        .map(keys.shown)
    }
    let catalog = KeyRowCatalog.groups.map { group, keys in
      KeyRowEditorState.Group(title: title(group), rows: free(keys))
    }
    let shortcuts = KeyRowEditorState.Group(
      title: KeyRowEditorWords.yourShortcuts,
      rows: free(keys.choice.shortcuts.map { KeyRowKey.shortcut($0.id) })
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
