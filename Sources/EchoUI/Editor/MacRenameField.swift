import SwiftUI

/// The field a Mac's name is changed in, in place in its row: the name as the editor holds it, each change, Return to
/// save and Escape to cancel sent to the editor.
struct MacRenameField: View {
  let editor: MacEditorState
  let send: (MacEditorEvent) -> Void

  var body: some View {
    RenameField(
      text: editor.name,
      placeholder: editor.placeholder,
      label: editor.nameLabel,
      change: { send(.name($0)) },
      save: { send(.save) },
      cancel: { send(.cancel) }
    )
  }
}
