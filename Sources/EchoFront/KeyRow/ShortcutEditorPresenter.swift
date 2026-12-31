import EchoModel
import EchoWire

/// The form for a shortcut of the person's own as it shows: new or edited, the four modifiers in macOS's order, its
/// key from the keys a shortcut holds, what to do under them or what the shortcut does on the Mac without asking, its
/// name and what it is called with none, and Save while it has a key; editing, Delete, which asks first while the
/// shortcut stands on the row or at full screen's sides. Pure.
package enum ShortcutEditorPresenter {
  /// The form's state.
  ///
  /// - Parameters:
  ///   - draft: The shortcut as it stands.
  ///   - choice: The person's keys, to tell whether the shortcut is among them.
  ///   - mac: The visited Mac's name, which a warning names; nil with no visit.
  /// - Returns: What it draws.
  package static func state(_ draft: ShortcutDraft, choice: KeyRowChoice, mac: String?) -> ShortcutEditorState {
    let shortcut = draft.written
    let stands = KeysPlace.allCases.contains { place in
      let row = choice.row(at: place)
      return row.part(of: .shortcut(draft.id)) != nil
    }
    let kept = choice.shortcut(draft.id)
    let start = kept.map(ShortcutDraft.init(editing:)) ?? ShortcutDraft(new: draft.id)
    return ShortcutEditorState(
      title: draft.isNew ? KeyRowEditorWords.newTitle : KeyRowEditorWords.editTitle,
      keysTitle: KeyRowEditorWords.shortcutKeys,
      modifiers: RowShortcutRules.modifiers.map { key, modifier in
        let isOn = draft.modifiers.contains(modifier)
        return ShortcutEditorState.Modifier(
          glyph: KeyCharacters.symbols(modifier),
          name: name(key),
          isOn: isOn,
          value: isOn ? KeyRowEditorWords.on : KeyRowEditorWords.off
        )
      },
      key: MenuRowState(
        title: KeyRowEditorWords.key,
        choices: [KeyRowEditorWords.noKey] + RowShortcutRules.keys.map(name),
        chosen: draft.key.flatMap { RowShortcutRules.keys.firstIndex(of: $0) }
          .map { $0 + 1 } ?? .zero
      ),
      keyFace: draft.key.map(RowShortcutRules.face) ?? KeyRowEditorWords.key,
      keysFootnote: shortcut.flatMap(RowShortcutRules.warning)
        .map { warning($0, mac: mac ?? KeyRowEditorWords.theMac) } ?? KeyRowEditorWords.keysHint,
      nameTitle: KeyRowEditorWords.name,
      name: draft.name,
      nameFootnote: draft.shortcut.map { KeyRowEditorWords.calledWithNoName(RowShortcutRules.keys($0)) }
        ?? KeyRowEditorWords.nameFootnote,
      save: KeyRowEditorWords.save,
      canSave: draft.shortcut != nil,
      isChanged: draft != start,
      delete: draft.isNew ? nil : KeyRowEditorWords.delete,
      deleteQuestion: draft.isNew || !stands
        ? nil
        : QuestionState(
          title: KeyRowEditorWords.deleteQuestion,
          message: KeyRowEditorWords.deleteMessage,
          confirm: KeyRowEditorWords.deleteConfirm,
          cancel: KeyRowEditorWords.cancel
        )
    )
  }

  /// The draft after the person typed its name, turned a modifier on or off, or picked its key; the same draft for
  /// Save and Delete, which the controller does.
  ///
  /// - Parameters:
  ///   - event: What they did.
  ///   - draft: The draft now.
  /// - Returns: The draft after it.
  package static func answer(_ event: ShortcutEditorEvent, to draft: ShortcutDraft) -> ShortcutDraft {
    var draft = draft
    switch event {
    case .name(let name):
      draft.name = name
    case .modifier(let place, let isOn):
      guard RowShortcutRules.modifiers.indices.contains(place) else {
        return draft
      }
      let modifier = RowShortcutRules.modifiers[place].modifier
      if isOn {
        draft.modifiers.insert(modifier)
      } else {
        draft.modifiers.remove(modifier)
      }
    case .key(let place):
      let index = place - 1
      draft.key = RowShortcutRules.keys.indices.contains(index) ? RowShortcutRules.keys[index] : nil
    case .save, .delete:
      break
    }
    return draft
  }

  // A key as its menu lists it: its name, as the row reads it.
  private static func name(_ key: KeyRowKey) -> String {
    KeyRowCapPresenter.cap(key, shortcuts: [])
      .name
  }

  private static func warning(_ warning: RowShortcutRules.Warning, mac: String) -> String {
    switch warning {
    case .emptiesTrash: KeyRowEditorWords.emptiesTrash(mac)
    case .voiceOver: KeyRowEditorWords.voiceOver(mac)
    case .locks: KeyRowEditorWords.locks(mac)
    case .logsOut: KeyRowEditorWords.logsOut(mac)
    }
  }
}
