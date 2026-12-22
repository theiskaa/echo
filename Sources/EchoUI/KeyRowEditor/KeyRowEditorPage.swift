import SwiftUI

/// Customize Keys, a page of Settings: the keys themselves, in the parts of the row they stand in, the left card's, the
/// middle's and the favorites, each with an empty place at its end while it takes another, and the right card's, which
/// stay, with the switch for the arrows. A key is dragged to a new place in its part or to another part, and dragged
/// out of the group it leaves the row; held, it shows a menu that does the same, and edits a shortcut of the person's
/// own. Under them the keys in no part, in their groups, a tap adding one to the middle's end, and New Shortcut…; the
/// Mac's commands, each with its switch for the panel shown while ⌘ is held; and Reset to Default, which asks first.
/// VoiceOver moves a key up or down its part, to another part, or off the row, from the key's actions.
struct KeyRowEditorPage: View {
  let state: KeyRowEditorState
  let send: (KeyRowEditorEvent) -> Void
  @State private var asksReset = false

  var body: some View {
    // Anywhere on the page but the keys' own group is out of the row.
    KeyDrop(drop: dropOut) { _ in
      SheetPage(title: state.title) {
        // A key let go on its own group but on no part stays where it was: the group takes it, so it never reaches
        // the page under it, which would take it off the row.
        KeyDrop(drop: state.holds) { _ in
          placedKeys
        }
        KeyRowEditorAdd(
          title: state.addTitle,
          groups: state.groups,
          newShortcut: state.newShortcut,
          add: { send(.place($0.key, .middle)) },
          new: { send(.newShortcut) },
          places: menuItems
        )
        commands
        FormGroup(look: .sheet, rowsLead: .nothing) {
          ActionRow(title: state.reset, isDestructive: true) { asksReset = true }
        }
      }
    }
    .confirmationDialog(state.resetQuestion.title, isPresented: $asksReset, titleVisibility: .visible) {
      Button(state.resetQuestion.confirm, role: .destructive) { send(.reset) }
      Button(state.resetQuestion.cancel, role: .cancel) {}
    } message: {
      Text(state.resetQuestion.message)
    }
    .animation(Motion.strong(Motion.crossFade), value: state.parts)
  }

  // The keys on the row, part by part, each part taking a key let go on it at its end; then the right card's keys,
  // which stay, and the arrows' switch.
  private var placedKeys: some View {
    FormGroup(title: state.yourKeys, footnote: state.dragHint, look: .sheet, rowsLead: .nothing) {
      ForEach(state.parts, id: \.part) { part in
        KeyDrop(drop: { drop($0, on: part.part, before: nil) }) { _ in
          KeyRowEditorPart(title: part.title, footnote: part.footnote) {
            if let lead = part.lead {
              tile(lead, in: part.part, before: part.rows.first?.key)
            }
            ForEach(part.rows) { row in
              placed(row, in: part.part)
            }
            if part.takesMore {
              KeyDrop(drop: { drop($0, on: part.part, before: nil) }) { over in
                KeyPlace(isTarget: over)
                  .padding(KeyRowLayout.editorReach)
              }
            }
          }
        }
      }
      KeyRowEditorPart(title: state.rightTitle, footnote: state.rightFootnote) {
        ForEach(state.right) { row in
          KeyTile(cap: row.cap)
            .padding(KeyRowLayout.editorReach)
            .accessibilityElement()
            .accessibilityLabel(row.spoken)
        }
      }
      SwitchRow(row: state.arrows) { send(.arrows($0)) }
    }
  }

  // A key in a part, which VoiceOver moves up and down it too.
  private func placed(_ row: KeyRowEditorState.Row, in part: KeyRowPart) -> some View {
    tile(row, in: part, before: row.key)
      .accessibilityAction(named: state.words.moveUp) { send(.step(row.key, -1)) }
      .accessibilityAction(named: state.words.moveDown) { send(.step(row.key, 1)) }
  }

  // A key's tile, which takes a key let go on it in its own place, or after it where it leads its part, is dragged, and
  // held shows its menu.
  private func tile(_ row: KeyRowEditorState.Row, in part: KeyRowPart, before: KeyRowKey?) -> some View {
    KeyDrop(drop: { drop($0, on: part, before: before) }) { over in
      KeyTile(cap: row.cap, isTarget: over)
        .padding(KeyRowLayout.editorReach)
    }
    .draggable(row.dragged)
    .contextMenu {
      menuItems(row)
      if row.removable {
        Button(state.words.remove, role: .destructive) { send(.remove(row.key)) }
      }
    }
    .accessibilityElement()
    .accessibilityLabel(row.spoken)
    .accessibilityActions {
      menuItems(row)
      if row.removable {
        Button(state.words.remove) { send(.remove(row.key)) }
      }
    }
  }

  // The Mac's commands, each with its keys and its switch that puts it on the panel shown while ⌘ is held.
  @ViewBuilder private var commands: some View {
    if !state.commands.isEmpty {
      FormGroup(title: state.commandsTitle, footnote: state.commandsFootnote, look: .sheet, rowsLead: .nothing) {
        ForEach(state.commands) { command in
          FormRow(title: command.item.name) {
            HStack(spacing: Spacing.m) {
              Text(command.item.keys)
                .font(Typography.rowValue)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
              Toggle(command.item.spoken, isOn: Binding(get: { command.isOn }, set: { send(.command(command.id, $0)) }))
                .toggleStyle(.switch)
                .labelsHidden()
            }
          }
        }
      }
    }
  }

  // A key's menu, and VoiceOver's actions: the parts that take it now, and Edit Shortcut… on the person's own.
  @ViewBuilder private func menuItems(_ row: KeyRowEditorState.Row) -> some View {
    ForEach(row.places.filter(\.isEnabled), id: \.part) { place in
      Button(place.title) { send(.place(row.key, place.part)) }
    }
    if let edit = row.edit {
      Button(edit) { send(.editShortcut(row.key)) }
    }
  }

  // A key of this page is taken wherever in the group it is let go, also where that changes nothing, as on itself or
  // on a part with no room.
  private func drop(_ dragged: String, on part: KeyRowPart, before: KeyRowKey?) -> Bool {
    state.dropped(dragged, on: part, before: before)
      .forEach(send)
    return state.holds(dragged)
  }

  private func dropOut(_ dragged: String) -> Bool {
    let changes = state.droppedOut(dragged)
    changes.forEach(send)
    return !changes.isEmpty
  }
}

#if DEBUG
  #Preview("The row as it comes, light and dark") {
    LightAndDark {
      NavigationStack {
        KeyRowEditorPage(state: PreviewStates.keyRowEditor) { _ in }
      }
      .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
    }
  }
#endif
