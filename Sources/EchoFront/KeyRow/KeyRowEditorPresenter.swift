import CoreGraphics
import EchoModel

/// Customize Keys as it shows: the row as it lays out, the left card's keys, the middle's and More's, each with the
/// parts it can move to, the left card's only while it has room; More, which stays, and the arrows' switch; and the
/// keys in no part, in the catalog's groups, the person's shortcuts last with New Shortcut; and the Mac's commands,
/// each on the panel shown while ⌘ is held or not. Pointing has no Remove. Pure.
package enum KeyRowEditorPresenter {
  /// Customize Keys' state.
  ///
  /// - Parameters:
  ///   - choice: The person's row and shortcuts.
  ///   - width: The width the row last laid out at; nil before it showed.
  ///   - here: The device the row shows on, whose row the preview is.
  /// - Returns: What it draws.
  package static func state(_ choice: KeyRowChoice, width: CGFloat?, here: Here = .iPad) -> KeyRowEditorState {
    let row = choice.row
    let more = KeyRowCapPresenter.cap(.more, shortcuts: [])
    let rowOf = { (key: KeyRowKey) in Self.row(key, in: choice) }
    return KeyRowEditorState(
      title: KeyRowEditorWords.title,
      preview: KeyRowCapPresenter.state(KeyRowDisplay(), choice: choice, isEnabled: true, here: here),
      previewWidth: width,
      scrolls: KeyRowEditorWords.scrolls,
      fits: KeyRowEditorWords.fits,
      parts: KeyRowPart.allCases.map { part in
        KeyRowEditorState.Part(
          part: part,
          title: title(part),
          footnote: footnote(part),
          rows: row[part].map(rowOf)
        )
      },
      rightTitle: KeyRowEditorWords.right,
      more: KeyRowEditorState.Row(
        key: .more,
        cap: more,
        spoken: KeyRowEditorWords.spoken(more.name, in: KeyRowEditorWords.right),
        removable: false,
        places: []
      ),
      arrows: SwitchRowState(title: KeyRowEditorWords.arrows, detail: nil, isOn: row.arrows),
      rightFootnote: KeyRowEditorWords.rightFootnote,
      addTitle: KeyRowEditorWords.addKeys,
      groups: groups(choice),
      words: KeyRowEditorState.Words(
        move: KeyRowEditorWords.move,
        remove: KeyRowEditorWords.remove,
        moveUp: KeyRowEditorWords.moveUp,
        moveDown: KeyRowEditorWords.moveDown,
        add: KeyRowEditorWords.add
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
      spoken: part.map { KeyRowEditorWords.spoken(cap.name, in: title($0)) } ?? cap.name,
      removable: part != nil,
      places: KeyRowPart.allCases
        .filter { $0 != part }
        .map {
          KeyRowEditorState.Place(title: words(title($0)), part: $0, isEnabled: KeyRowEditing.canTake($0, in: row))
        },
      edit: edit
    )
  }

  // The catalog's keys in no part, by group, and the person's shortcuts in none, with New Shortcut.
  private static func groups(_ choice: KeyRowChoice) -> [KeyRowEditorState.Group] {
    let placed = Set(choice.row.placed)
    let free = { (keys: [KeyRowKey]) in
      keys.filter { !placed.contains($0) }
        .map { row($0, in: choice) }
    }
    let catalog = KeyRowCatalog.groups.compactMap { group, keys -> KeyRowEditorState.Group? in
      let rows = free(keys)
      return rows.isEmpty ? nil : KeyRowEditorState.Group(title: title(group), rows: rows)
    }
    let shortcuts = KeyRowEditorState.Group(
      title: KeyRowEditorWords.yourShortcuts,
      rows: free(choice.shortcuts.map { KeyRowKey.shortcut($0.id) }),
      new: KeyRowEditorWords.newShortcut
    )
    return catalog + [shortcuts]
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
    case .left: KeyRowEditorWords.leftFootnote
    case .middle: KeyRowEditorWords.middleFootnote
    case .more: KeyRowEditorWords.moreFootnote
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
