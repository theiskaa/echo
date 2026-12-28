import SwiftUI

/// The keys in no part in Customize Keys, to add: each group's name over its keys, a tile each with its name under it,
/// as many across as fit. A tap adds a key to the middle's end; it can be dragged to a place of its own; and held, it
/// shows the menu given, the parts it can go to. Last, the row that opens the form for a shortcut of the person's own.
struct KeyRowEditorAdd<Places: View>: View {
  let title: String
  let groups: [KeyRowEditorState.Group]
  /// "New Shortcut…".
  let newShortcut: String
  /// The key being dragged; nil while none is.
  var held: KeyRowKey?
  /// Whether a group's keys can be lifted now, and make room for one dragged over them.
  var canMove: (KeyRowEditorState.Group) -> Bool = { _ in true }
  /// Adds a key to the middle's end.
  let add: (KeyRowEditorState.Row) -> Void
  /// Opens the form for a new shortcut.
  let new: () -> Void
  /// The parts a key can go to, as a menu's items and as VoiceOver's actions.
  @ViewBuilder let places: (KeyRowEditorState.Row) -> Places
  @Environment(\.dynamicTypeSize) private var textSize
  @ScaledMetric(relativeTo: .caption) private var cell = KeyRowLayout.editorAddCell

  var body: some View {
    FormGroup(title: title, look: .sheet, rowsLead: .nothing) {
      ForEach(groups, id: \.title) { group in
        VStack(alignment: .leading, spacing: Spacing.m) {
          Text(group.title)
            .font(Typography.caption)
            .foregroundStyle(Colors.secondaryLabel)
            .accessibilityAddTraits(.isHeader)
          LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.m) {
            ForEach(group.rows) { row in
              key(row)
            }
            .movable(on: .group(group.title), isOn: canMove(group))
          }
        }
        .padding(FormLook.sheet.rowInset)
      }
      ActionRow(title: newShortcut, action: new)
    }
  }

  private var columns: [GridItem] {
    listed
      ? [GridItem(.flexible(), alignment: .leading)]
      : [GridItem(.adaptive(minimum: cell), spacing: KeyRowLayout.editorGap, alignment: .top)]
  }

  // Whether each key has a line of its own, its name beside it: where text is at an accessibility size.
  private var listed: Bool {
    textSize.isAccessibilitySize
  }

  private var layout: AnyLayout {
    listed ? AnyLayout(HStackLayout(spacing: Spacing.m)) : AnyLayout(VStackLayout(spacing: Spacing.xs))
  }

  private func key(_ row: KeyRowEditorState.Row) -> some View {
    Button {
      add(row)
    } label: {
      layout {
        KeyTile(cap: row.cap)
          .modifier(KeyHeld(isHeld: held == row.key))
        // Its tile alone is dragged: the name fades in under it once it is back.
        Text(row.cap.name)
          .font(Typography.caption)
          .lineLimit(listed ? nil : 2)
          .multilineTextAlignment(listed ? .leading : .center)
          .opacity(held == row.key ? 0 : 1)
          .animation(Motion.strong(Motion.crossFade), value: held == row.key)
      }
      .frame(maxWidth: .infinity, alignment: listed ? .leading : .center)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .keyLift(row)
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
