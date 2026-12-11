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
    List {
      Section {
        TextField(state.nameTitle, text: Binding(get: { state.name }, set: { send(.name($0)) }))
      } header: {
        Text(state.nameTitle)
      } footer: {
        Text(state.nameFootnote)
      }
      Section {
        ForEach(state.modifiers.indices, id: \.self) { index in
          let modifier = state.modifiers[index]
          Toggle(modifier.title, isOn: Binding(get: { modifier.isOn }, set: { send(.modifier(index, $0)) }))
        }
        Picker(state.key.title, selection: Binding(get: { state.key.chosen }, set: { send(.key($0)) })) {
          ForEach(state.key.choices.indices, id: \.self) { index in
            Text(state.key.choices[index])
              .tag(index)
          }
        }
      } header: {
        Text(state.keysTitle)
      } footer: {
        footer
      }
      if let delete = state.delete {
        Section {
          Button(delete, role: .destructive) {
            if state.deleteQuestion == nil {
              send(.delete)
            } else {
              asksDelete = true
            }
          }
        }
      }
    }
    .editingList()
    .sheetPageTitle(state.title)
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

  // How it will show on its key, and what it does without asking.
  @ViewBuilder private var footer: some View {
    VStack(alignment: .leading, spacing: Spacing.xs) {
      if let shown = state.shown {
        Text(shown)
          .font(Typography.rowKey)
          .foregroundStyle(.primary)
      }
      if let warning = state.warning {
        Label(warning, systemImage: "exclamationmark.triangle.fill")
          .symbolRenderingMode(.multicolor)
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
