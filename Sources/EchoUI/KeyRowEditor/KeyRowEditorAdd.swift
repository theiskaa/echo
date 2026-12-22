import SwiftUI

/// The keys in no part in Customize Keys, to add: each group's name over its keys, a tile each with its name under it,
/// as many across as fit. A tap adds a key to the middle's end; it can be dragged to a place of its own; and held, it
/// shows the menu given, the parts it can go to. Last, the row that opens the form for a shortcut of the person's own.
struct KeyRowEditorAdd<Places: View>: View {
  let title: String
  let groups: [KeyRowEditorState.Group]
  /// "New Shortcut…".
  let newShortcut: String
  /// Adds a key to the middle's end.
  let add: (KeyRowEditorState.Row) -> Void
  /// Opens the form for a new shortcut.
  let new: () -> Void
  /// The parts a key can go to, as a menu's items and as VoiceOver's actions.
  @ViewBuilder let places: (KeyRowEditorState.Row) -> Places

  var body: some View {
    FormGroup(title: title, look: .sheet, rowsLead: .nothing) {
      ForEach(groups, id: \.title) { group in
        VStack(alignment: .leading, spacing: Spacing.m) {
          Text(group.title)
            .font(Typography.caption)
            .foregroundStyle(.secondary)
            .accessibilityAddTraits(.isHeader)
          LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.m) {
            ForEach(group.rows) { row in
              key(row)
            }
          }
        }
        .padding(FormLook.sheet.rowInset)
      }
      ActionRow(title: newShortcut, isPlain: true, action: new)
    }
  }

  private var columns: [GridItem] {
    [GridItem(.adaptive(minimum: KeyRowLayout.editorAddCell), spacing: KeyRowLayout.editorGap, alignment: .top)]
  }

  private func key(_ row: KeyRowEditorState.Row) -> some View {
    Button {
      add(row)
    } label: {
      VStack(spacing: Spacing.xs) {
        KeyTile(cap: row.cap)
        Text(row.cap.name)
          .font(Typography.caption)
          .lineLimit(2)
          .multilineTextAlignment(.center)
      }
      .frame(maxWidth: .infinity)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .draggable(row.dragged)
    .contextMenu {
      places(row)
    }
    .accessibilityLabel(row.spoken)
    .accessibilityActions {
      places(row)
    }
  }
}

#if DEBUG
  #Preview("Two groups of keys to add and New Shortcut, light and dark") {
    LightAndDark(alignment: .top) {
      KeyRowEditorAdd(
        title: PreviewStates.keyRowEditor.addTitle,
        groups: PreviewStates.keyRowEditor.groups,
        newShortcut: PreviewStates.keyRowEditor.newShortcut,
        add: { _ in },
        new: {}
      ) { row in
        ForEach(row.places, id: \.part) { place in
          Button(place.title) {}
        }
      }
      .sampleColumn(on: Colors.page)
    }
  }
#endif
