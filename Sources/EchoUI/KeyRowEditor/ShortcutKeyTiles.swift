import SwiftUI

/// The keys of a shortcut in its form, which are the control: the four modifiers each a key to tap, filled in the
/// accent while the shortcut holds it, and the last key a key of its own that opens the menu of every key a shortcut
/// holds. What stands in the row is the shortcut, in macOS's order. No key is narrower than a key of the keys row,
/// and where the five don't fit on one line so, as with a long last key at a large text size, the last key takes a
/// line of its own under the four. The page caps its text at the largest a key takes, so the four always fit.
struct ShortcutKeyTiles: View {
  let state: ShortcutEditorState
  let send: (ShortcutEditorEvent) -> Void
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var height = KeyRowLayout.shortcutTile
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var least = KeyRowLayout.key

  var body: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: KeyRowLayout.editorGap) {
        modifiers
        lastKey
      }
      VStack(alignment: .leading, spacing: KeyRowLayout.editorGap) {
        HStack(spacing: KeyRowLayout.editorGap) {
          modifiers
        }
        lastKey
      }
    }
    .padding(FormLook.sheet.rowInset)
  }

  private var modifiers: some View {
    ForEach(state.modifiers.indices, id: \.self) { index in
      modifier(state.modifiers[index]) { send(.modifier(index, $0)) }
    }
  }

  private var lastKey: some View {
    Menu {
      Picker(state.key.title, selection: Binding(get: { state.key.chosen }, set: { send(.key($0)) })) {
        ForEach(state.key.choices.indices, id: \.self) { index in
          Text(state.key.choices[index])
            .tag(index)
        }
      }
    } label: {
      HStack(spacing: Spacing.xs) {
        Text(state.keyFace)
          .font(Typography.shortcutTile)
          .lineLimit(1)
        Image(systemName: "chevron.up.chevron.down")
          .font(Typography.chevron)
          .foregroundStyle(Colors.secondaryLabel)
      }
      // The colour itself, as a menu's label draws the primary style in its tint.
      .foregroundStyle(Color.primary)
      // The last key keeps its whole name, and the modifiers share what is left.
      .fixedSize()
      .padding(.horizontal, Spacing.m)
      .frame(minWidth: height, minHeight: height)
      .overlay {
        shape
          .strokeBorder(Colors.groupStroke, lineWidth: 1)
      }
      .contentShape(shape)
    }
    .accessibilityLabel(state.key.title)
    .accessibilityValue(state.key.chosenTitle)
  }

  private func modifier(_ modifier: ShortcutEditorState.Modifier, set: @escaping (Bool) -> Void) -> some View {
    Button {
      set(!modifier.isOn)
    } label: {
      Text(modifier.glyph)
        .font(Typography.shortcutTile)
        .fixedSize()
        .foregroundStyle(modifier.isOn ? AnyShapeStyle(Colors.onAccent) : AnyShapeStyle(.primary))
        .frame(minWidth: least, maxWidth: .infinity, minHeight: height)
        .background(modifier.isOn ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(Colors.fill), in: shape)
        .contentShape(shape)
    }
    .buttonStyle(.plain)
    .accessibilityLabel(modifier.name)
    .accessibilityValue(modifier.value)
    .accessibilityAddTraits(.isToggle)
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: KeyRowLayout.tileCorner, style: .continuous)
  }
}

#if DEBUG
  #Preview("⇧⌘F4, and with nothing picked, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.l) {
        FormGroup(look: .sheet, rowsLead: .nothing) {
          ShortcutKeyTiles(state: PreviewStates.shortcutEditor) { _ in }
        }
        FormGroup(look: .sheet, rowsLead: .nothing) {
          ShortcutKeyTiles(state: PreviewStates.shortcutEditorEmpty) { _ in }
        }
      }
      .sampleColumn(on: Colors.page)
    }
  }
#endif
