import SwiftUI

/// The editor of a Mac's name and icon as a page of a sheet, where a popover has no room, as on a phone: the Mac on the
/// tile the home draws it on with its name's field beside it, who sees the name under them, the icons to choose from,
/// the chosen one on that tile, and Reset. The round button that cancels and Save are in the sheet's bar, in sight
/// whatever the keyboard covers, and the rest scrolls. The name's field takes the keys as it opens; Return saves, Esc
/// cancels. A window with room for it has the same in a popover (``MacEditor``).
struct MacEditorPage: View {
  let editor: MacEditorState
  let send: (MacEditorEvent) -> Void
  @FocusState private var nameFocused: Bool

  var body: some View {
    NavigationStack {
      SheetPage(title: editor.title) {
        FormGroup(footnote: editor.note, look: .page) {
          FormRow(symbol: editor.icon.symbol, isDevice: true) {
            field
          }
        }
        if !editor.choices.isEmpty {
          FormGroup(title: editor.iconsLabel, look: .sheet, rowsLead: .nothing) {
            icons
          }
        }
        FormGroup(look: .sheet) {
          ActionRow(title: editor.reset) { send(.reset) }
            .disabled(!editor.canReset)
        }
      }
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button(editor.cancel, systemImage: MobileBarLayout.leaveSymbol, role: .close) { send(.cancel) }
        }
        ToolbarItem(placement: .confirmationAction) {
          Button(editor.save) { send(.save) }
            .buttonStyle(.glassProminent)
            .keyboardShortcut(.defaultAction)
        }
      }
    }
    .modifier(BarOnTop())
    .background {
      EscapeKey(title: editor.cancel) { send(.cancel) }
    }
    .onAppear { nameFocused = true }
  }

  private var field: some View {
    TextField(
      editor.nameLabel,
      text: Binding(get: { editor.name }, set: { send(.name($0)) }),
      prompt: Text(editor.placeholder)
    )
    .rowField()
    .focused($nameFocused)
    .submitLabel(.done)
    .onSubmit { send(.save) }
    // The field, which has the keys, takes a keyboard's Esc first.
    .onKeyPress(.escape) {
      send(.cancel)
      return .handled
    }
    .accessibilityHint(editor.placeholder)
  }

  // In one row as wide as the card, or in two where a window is too narrow for that.
  private var icons: some View {
    ViewThatFits(in: .horizontal) {
      Grid(horizontalSpacing: 0, verticalSpacing: 0) {
        row(editor.choices[...])
      }
      Grid(horizontalSpacing: 0, verticalSpacing: 0) {
        row(editor.choices.prefix(half))
        row(editor.choices.dropFirst(half))
      }
    }
    .padding(Spacing.s)
    .accessibilityElement(children: .contain)
  }

  private var half: Int {
    (editor.choices.count + 1) / 2
  }

  private func row(_ choices: ArraySlice<MacIconChoice>) -> some View {
    GridRow {
      ForEach(choices) { choice in
        Button {
          send(.icon(choice.icon))
        } label: {
          Tile(
            symbol: choice.icon.symbol,
            side: HomeLayout.tile,
            iconSize: HomeLayout.tileIcon,
            shape: .square,
            corner: HomeLayout.tileCorner,
            background: choice.isSelected ? Colors.fill : .clear,
            foreground: choice.isSelected ? Colors.label : Colors.device
          )
          .frame(maxWidth: .infinity)
          .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(choice.name)
        .accessibilityAddTraits(choice.isSelected ? .isSelected : [])
      }
    }
  }
}

#if DEBUG
  #Preview("Named, and its own name, light and dark") {
    LightAndDark {
      HStack(spacing: 0) {
        ForEach([PreviewStates.editorNamed, PreviewStates.editorOwnName], id: \.target) { editor in
          MacEditorPage(editor: editor) { _ in }
            .frame(width: PreviewStates.phoneWidth, height: SettingsLayout.size.height)
        }
      }
    }
  }
#endif
