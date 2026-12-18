import EchoLink
import EchoModel

/// The editor's state, from the draft, wherever a Mac's name and icon are changed. An iPhone's or an iPad's own name is
/// changed in the same editor, drawn with its own icon and no icons to pick. Pure.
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
    let own = edit.mac == .thisDevice ? here.ownIcon : nil
    let icon = own ?? look.shownIcon(own: edit.own)
    let offered = own == nil ? MacIcon.macs : []
    return MacEditorState(
      target: target,
      place: edit.place,
      name: edit.name,
      placeholder: edit.own,
      nameLabel: MacEditorWords.name,
      note: edit.mac == .thisDevice ? MacEditorWords.othersSee(here) : MacEditorWords.onlyHere(here),
      icon: icon,
      choices: offered.map { MacIconChoice(icon: $0, name: MacEditorWords.icon($0), isSelected: $0 == icon) },
      iconsLabel: MacEditorWords.icon,
      reset: MacEditorWords.reset,
      canReset: !look.isEmpty,
      cancel: MacEditorWords.cancel,
      save: MacEditorWords.save
    )
  }

  /// The editor for the Mac being changed, at its row as the window lists it now.
  ///
  /// - Parameters:
  ///   - edit: The draft.
  ///   - macs: The Macs the window lists.
  ///   - here: The device the person is at.
  /// - Returns: What the editor draws; nil once another Mac being changed is no longer listed.
  package static func state(_ edit: MacEdit, in macs: [ListedMac], here: Here) -> MacEditorState? {
    switch edit.mac {
    case .thisDevice:
      state(edit, target: .thisMac, here: here)
    case .other(let id):
      macs.first { $0.choiceID == id }
        .map { state(edit, target: .mac($0.id), here: here) }
    }
  }
}
