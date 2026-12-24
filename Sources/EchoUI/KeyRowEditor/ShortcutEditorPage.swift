import SwiftUI

/// The form for a shortcut of the person's own on the keys row, a page of Settings: its keys first, which are the
/// control (``ShortcutKeyTiles``), with what to do under them or what the shortcut does on the Mac without asking; its
/// name, and what it is called with none; and Save in the bar, across from the way back, which leaves the shortcut as
/// it was. Once the shortcut is changed, pulling the sheet down no longer closes it. Editing one, Delete Shortcut ends
/// it, and asks first while the shortcut stands on the row.
struct ShortcutEditorPage: View {
  let state: ShortcutEditorState
  let send: (ShortcutEditorEvent) -> Void
  @State private var asksDelete = false

  var body: some View {
    SheetPage(title: state.title) {
      FormGroup(title: state.keysTitle, footnote: state.keysFootnote, look: .sheet, rowsLead: .nothing) {
        ShortcutKeyTiles(state: state, send: send)
          .dynamicTypeSize(...KeyRowLayout.largestText)
      }
      FormGroup(title: state.nameTitle, footnote: state.nameFootnote, look: .sheet, rowsLead: .nothing) {
        FormRow {
          TextField(state.nameTitle, text: Binding(get: { state.name }, set: { send(.name($0)) }))
            .rowField()
        }
      }
      if let delete = state.delete {
        FormGroup(look: .sheet) {
          ActionRow(title: delete, isDestructive: true) {
            if state.deleteQuestion == nil {
              send(.delete)
            } else {
              asksDelete = true
            }
          }
        }
      }
    }
    .interactiveDismissDisabled(state.isChanged)
    .toolbar {
      ToolbarItem(placement: .confirmationAction) {
        Button(state.save) { send(.save) }
          .buttonStyle(.glassProminent)
          .disabled(!state.canSave)
      }
    }
    .confirmationDialog(state.deleteQuestion?.title ?? "", isPresented: $asksDelete, titleVisibility: .visible) {
      if let question = state.deleteQuestion {
        Button(question.confirm, role: .destructive) { send(.delete) }
        Button(question.cancel, role: .cancel) {}
      }
    } message: {
      if let question = state.deleteQuestion {
        Text(question.message)
      }
    }
  }
}

#if DEBUG
  #Preview("A new shortcut, light and dark") {
    LightAndDark {
      NavigationStack {
        ShortcutEditorPage(state: PreviewStates.shortcutEditor) { _ in }
      }
      .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
    }
  }
#endif
