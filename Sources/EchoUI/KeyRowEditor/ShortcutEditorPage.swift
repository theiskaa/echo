import SwiftUI

/// The form for a shortcut of the person's own on the keys row, a page of Settings: its name, the four modifiers in
/// macOS's order and its key from a menu, how it will show on its key, a line where it acts on the Mac without asking,
/// and Cancel and Save in the bar. Editing one, Delete Shortcut ends it, and asks first while the shortcut stands on
/// the row.
struct ShortcutEditorPage: View {
  let state: ShortcutEditorState
  let send: (ShortcutEditorEvent) -> Void
  @State private var asksDelete = false

  var body: some View {
    SheetPage(title: state.title) {
      FormGroup(title: state.nameTitle, footnote: state.nameFootnote, look: .sheet, rowsLead: .nothing) {
        FormRow {
          TextField(state.nameTitle, text: Binding(get: { state.name }, set: { send(.name($0)) }))
            .rowField()
        }
      }
      FormGroup(title: state.keysTitle, footnote: state.warning, look: .sheet, rowsLead: .nothing) {
        ForEach(state.modifiers.indices, id: \.self) { index in
          SwitchRow(row: state.modifiers[index]) { send(.modifier(index, $0)) }
        }
        MenuRow(row: state.key) { send(.key($0)) }
        if !state.shown.isEmpty {
          FormRow {
            ShortcutKeys(keys: state.shown, label: state.spoken)
          }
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
    .navigationBarBackButtonHidden()
    .toolbar {
      ToolbarItem(placement: .cancellationAction) {
        Button(state.cancel) { send(.cancel) }
      }
      ToolbarItem(placement: .confirmationAction) {
        Button(state.save) { send(.save) }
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
