import SwiftUI

/// The editor of a Mac's name and icon, in a popover: the Mac drawn large as it will show, its name with who sees it,
/// the icons to choose from, and Reset, Cancel and Save, one under another where text grows past their room. The
/// name's field takes the keys as it opens; Return saves, Esc cancels. Where text grows, as on iOS, it is as wide as
/// its icons at most and scrolls where it is taller than its room, as in a sheet with the keyboard up; one that fits
/// stands in the room's middle.
struct MacEditor: View {
  let editor: MacEditorState
  let send: (MacEditorEvent) -> Void
  @FocusState private var nameFocused: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // The height of the room it scrolls in, where it scrolls.
  @State private var room: CGFloat = 0

  var body: some View {
    if ControlLayout.growsWithText {
      ScrollView {
        form
          .frame(maxWidth: EditorLayout.width)
          .frame(maxWidth: .infinity, minHeight: room)
      }
      .scrollBounceBehavior(.basedOnSize)
      .onGeometryChange(for: CGFloat.self) { proxy in
        proxy.size.height
      } action: { height in
        room = height
      }
    } else {
      form
        .frame(width: EditorLayout.width)
    }
  }

  private var form: some View {
    VStack(spacing: EditorLayout.gap) {
      Image(systemName: editor.icon.symbol)
        .resizable()
        .scaledToFit()
        .fontWeight(.thin)
        // Not `.secondary`, which turns vibrant on glass and takes the colour of what is behind.
        .foregroundStyle(Palette.device)
        .contentTransition(iconChange)
        .frame(width: EditorLayout.figure, height: EditorLayout.figure)
        .accessibilityHidden(true)
      VStack(spacing: EditorLayout.noteGap) {
        TextField(
          editor.nameLabel,
          text: Binding(get: { editor.name }, set: { send(.name($0)) }),
          prompt: Text(editor.placeholder)
        )
        .textFieldStyle(.plain)
        .font(Typography.name)
        .padding(.horizontal, Spacing.s)
        .controlHeight(ControlLayout.largeButton)
        .background(FieldGround())
        .multilineTextAlignment(.center)
        .focused($nameFocused)
        .accessibilityHint(editor.placeholder)
        // With Cancel's shortcut below, Esc says Cancel before the popover closes itself, which would keep the draft;
        // tried in the popover, either alone lost Esc to the closing. On iOS the field, which has the keys, takes a
        // keyboard's Esc first the same way.
        #if os(macOS)
          .onExitCommand { send(.cancel) }
        #else
          .onKeyPress(.escape) {
            send(.cancel)
            return .handled
          }
        #endif
        Text(editor.note)
          .font(Typography.caption)
          .foregroundStyle(.secondary)
          .multilineTextAlignment(EditorLayout.noteAlignment)
          .fixedSize(horizontal: false, vertical: ControlLayout.growsWithText)
      }
      HStack(spacing: EditorLayout.choiceGap) {
        ForEach(editor.choices) { choice in
          IconChoice(symbol: choice.icon.symbol, name: choice.name, isSelected: choice.isSelected) {
            send(.icon(choice.icon))
          }
        }
      }
      .accessibilityElement(children: .contain)
      .accessibilityLabel(editor.iconsLabel)
      buttons
        .padding(.top, EditorLayout.buttonsGap)
    }
    .padding(EditorLayout.padding)
    .animation(Motion.strong(Motion.crossFade), value: editor.icon)
    .onAppear { nameFocused = true }
  }

  // Reset at the leading side, Cancel and Save at the trailing. Where text grows past their room, as at an
  // accessibility size on iOS, they stand one under another, Save first, each as wide as the editor, so none breaks
  // inside a word.
  @ViewBuilder private var buttons: some View {
    if ControlLayout.growsWithText {
      ViewThatFits(in: .horizontal) {
        buttonRow
        VStack(spacing: Spacing.s) {
          save(fills: true)
          cancel(fills: true)
          reset(fills: true)
        }
      }
    } else {
      buttonRow
    }
  }

  private var buttonRow: some View {
    HStack(spacing: Spacing.s) {
      reset(fills: false)
      Spacer(minLength: 0)
      cancel(fills: false)
      save(fills: false)
    }
  }

  private func reset(fills: Bool) -> some View {
    Button(editor.reset) { send(.reset) }
      .buttonStyle(.capsule(.quiet, EditorLayout.buttons, fills: fills))
      .disabled(!editor.canReset)
  }

  private func cancel(fills: Bool) -> some View {
    Button(editor.cancel) { send(.cancel) }
      .buttonStyle(.capsule(.quiet, EditorLayout.buttons, fills: fills))
      .keyboardShortcut(.cancelAction)
  }

  private func save(fills: Bool) -> some View {
    Button(editor.save) { send(.save) }
      .buttonStyle(.capsule(.quietDefault, EditorLayout.buttons, fills: fills))
      .keyboardShortcut(.defaultAction)
  }

  private var iconChange: ContentTransition {
    reduceMotion ? .opacity : .symbolEffect(.replace)
  }
}

#if DEBUG
  #Preview("Named, and its own name, light and dark") {
    HStack(spacing: Spacing.l) {
      ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
        VStack(spacing: Spacing.l) {
          MacEditor(editor: PreviewStates.editorNamed) { _ in }
          MacEditor(editor: PreviewStates.editorOwnName) { _ in }
        }
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: Radius.panel))
        .padding(Spacing.l)
        .background(Palette.card)
        .environment(\.colorScheme, scheme)
      }
    }
  }
#endif
