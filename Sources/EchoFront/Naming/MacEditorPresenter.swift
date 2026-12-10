import EchoUI

/// The editor's state, from the draft, wherever a Mac's name and icon are changed. Pure.
package enum MacEditorPresenter {
  /// The editor.
  ///
  /// - Parameters:
  ///   - edit: The draft.
  ///   - target: The Mac's row as the window draws it now.
  ///   - here: The device the person is at, which the note under another Mac's name names.
  /// - Returns: What the editor draws.
  package static func state(_ edit: MacEdit, target: EditTarget, here: Here) -> MacEditorState {
    let look = edit.look
    let icon = look.shownIcon(own: edit.own)
    return MacEditorState(
      target: target,
      place: edit.place,
      name: edit.name,
      placeholder: edit.own,
      nameLabel: MacEditorWords.name,
      note: edit.mac == .thisMac ? MacEditorWords.othersSee : MacEditorWords.onlyHere(here),
      icon: icon,
      choices: MacIcon.macs.map { MacIconChoice(icon: $0, name: MacEditorWords.icon($0), isSelected: $0 == icon) },
      iconsLabel: MacEditorWords.icon,
      reset: MacEditorWords.reset,
      canReset: !look.isEmpty,
      cancel: MacEditorWords.cancel,
      save: MacEditorWords.save
    )
  }
}
