import EchoFront
import EchoUI
import EchoWire

/// The form for a shortcut of the person's own as it shows: new or edited, its name, the four modifiers in macOS's
/// order, its key from the keys a shortcut holds, how it will show on its key, what it does on the Mac without asking,
/// and Save while it has a key; editing, Delete, which asks first while the shortcut stands on the row. Pure.
nonisolated enum ShortcutEditorPresenter {
  /// The form's state.
  ///
  /// - Parameters:
  ///   - draft: The shortcut as it stands.
  ///   - choice: The person's row, to tell whether the shortcut stands on it.
  ///   - mac: The visited Mac's name, which a warning names; nil with no visit.
  /// - Returns: What it draws.
  static func state(_ draft: ShortcutDraft, choice: KeyRowChoice, mac: String?) -> ShortcutEditorState {
    let shortcut = draft.shortcut
    let onRow = choice.row.part(of: .shortcut(draft.id)) != nil
    return ShortcutEditorState(
      title: draft.isNew ? KeyRowEditorWords.newTitle : KeyRowEditorWords.editTitle,
      nameTitle: KeyRowEditorWords.name,
      name: draft.name,
      nameFootnote: KeyRowEditorWords.nameFootnote,
      keysTitle: KeyRowEditorWords.shortcutKeys,
      modifiers: RowShortcutRules.modifiers.map { modifier in
        SwitchRowState(title: title(modifier), detail: nil, isOn: draft.modifiers.contains(modifier))
      },
      key: MenuRowState(
        title: KeyRowEditorWords.key,
        choices: [KeyRowEditorWords.chooseKey] + RowShortcutRules.keys.map(name),
        chosen: draft.key.flatMap { RowShortcutRules.keys.firstIndex(of: $0) }
          .map { $0 + 1 } ?? .zero
      ),
      shown: shortcut.map(RowShortcutRules.keys),
      warning: shortcut.flatMap(RowShortcutRules.warning)
        .map { warning($0, mac: mac ?? KeyRowEditorWords.theMac) },
      save: KeyRowEditorWords.save,
      canSave: shortcut != nil,
      cancel: KeyRowEditorWords.cancel,
      delete: draft.isNew ? nil : KeyRowEditorWords.delete,
      deleteQuestion: draft.isNew || !onRow
        ? nil
        : ShortcutEditorState.Question(
          title: KeyRowEditorWords.deleteQuestion,
          message: KeyRowEditorWords.deleteMessage,
          confirm: KeyRowEditorWords.deleteConfirm,
          cancel: KeyRowEditorWords.cancel
        )
    )
  }

  /// The draft after the person typed its name, turned a modifier on or off, or picked its key; the same draft for
  /// Save, Cancel and Delete, which the controller does.
  ///
  /// - Parameters:
  ///   - event: What they did.
  ///   - draft: The draft now.
  /// - Returns: The draft after it.
  static func answer(_ event: ShortcutEditorEvent, to draft: ShortcutDraft) -> ShortcutDraft {
    var draft = draft
    switch event {
    case .name(let name):
      draft.name = name
    case .modifier(let place, let isOn):
      guard RowShortcutRules.modifiers.indices.contains(place) else {
        return draft
      }
      if isOn {
        draft.modifiers.insert(RowShortcutRules.modifiers[place])
      } else {
        draft.modifiers.remove(RowShortcutRules.modifiers[place])
      }
    case .key(let place):
      let index = place - 1
      draft.key = RowShortcutRules.keys.indices.contains(index) ? RowShortcutRules.keys[index] : nil
    case .save, .cancel, .delete:
      break
    }
    return draft
  }

  // A key as its menu lists it: its name, as the row reads it.
  private static func name(_ key: KeyRowKey) -> String {
    KeyRowPresenter.cap(key, shortcuts: [])
      .name
  }

  private static func title(_ modifier: Modifiers) -> String {
    let key: KeyRowKey =
      switch modifier {
      case .control: .control
      case .option: .option
      case .shift: .shift
      default: .command
      }
    let cap = KeyRowPresenter.cap(key, shortcuts: [])
    return KeyRowEditorWords.modifier(KeyCharacters.symbols(modifier), cap.name)
  }

  private static func warning(_ warning: RowShortcutRules.Warning, mac: String) -> String {
    switch warning {
    case .emptiesTrash: KeyRowEditorWords.emptiesTrash(mac)
    case .voiceOver: KeyRowEditorWords.voiceOver(mac)
    }
  }
}
