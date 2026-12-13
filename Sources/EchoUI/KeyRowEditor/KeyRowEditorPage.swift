import SwiftUI

/// Customize Keys, a page of Settings: the row as it lays out at the window's width, its touches off, with a line
/// saying whether its middle scrolls there; the left card's keys, the middle's and More's, each ready to drag into a
/// new order or remove, with a menu that moves it to another part; More, which stays, and the switch for the arrows;
/// the keys in no part, in their groups, each with a plus that adds it to the middle and, held, a menu of the parts it
/// can go to; the Mac's commands, each with its switch for the panel shown while ⌘ is held; and Reset to Default, which
/// asks first. VoiceOver moves a key up or down its part, to another part, or off the row, from the key's actions.
struct KeyRowEditorPage: View {
  let state: KeyRowEditorState
  let send: (KeyRowEditorEvent) -> Void
  // How the preview laid out, which the line under it says.
  @State private var mode: KeyRowMode?
  @State private var asksReset = false

  var body: some View {
    List {
      Section {
        KeyRowEditorPreview(state: state.preview, width: state.previewWidth) { mode = $0 }
      } footer: {
        if let mode {
          Text(state.line(for: mode))
        }
      }
      parts
      Section {
        KeyRowEditorRow(row: state.more)
        Toggle(state.arrows.title, isOn: Binding(get: { state.arrows.isOn }, set: { send(.arrows($0)) }))
      } header: {
        Text(state.rightTitle)
      } footer: {
        Text(state.rightFootnote)
      }
      commands
      keysToAdd
      Section {
        Button(state.reset, role: .destructive) { asksReset = true }
      }
    }
    // Always ready to move and remove, in iOS's grouped look on the page's ground, as Settings' pages stand on it.
    .scrollContentBackground(.hidden)
    .background(Palette.listGround)
    #if os(iOS)
      .listStyle(.insetGrouped)
      .environment(\.editMode, .constant(.active))
    #endif
    .sheetPageTitle(state.title)
    .confirmationDialog(state.resetQuestion.title, isPresented: $asksReset, titleVisibility: .visible) {
      Button(state.resetQuestion.confirm, role: .destructive) { send(.reset) }
      Button(state.resetQuestion.cancel, role: .cancel) {}
    } message: {
      Text(state.resetQuestion.message)
    }
    .animation(Motion.strong(Motion.crossFade), value: state.parts)
  }

  // The left card, the middle and More: each one's keys, to drag into a new order and to remove.
  private var parts: some View {
    ForEach(state.parts, id: \.part) { part in
      Section {
        ForEach(part.rows) { row in
          placed(row)
            .deleteDisabled(!row.removable)
        }
        .onMove { send(.reorder(part.part, $0, $1)) }
        .onDelete { offsets in
          for offset in offsets {
            send(.remove(part.rows[offset].key))
          }
        }
      } header: {
        Text(part.title)
      } footer: {
        Text(part.footnote)
      }
    }
  }

  // The Mac's commands, each with its switch that puts it on the panel shown while ⌘ is held or takes it off.
  @ViewBuilder private var commands: some View {
    if !state.commands.isEmpty {
      Section {
        ForEach(state.commands) { command in
          Toggle(isOn: Binding(get: { command.isOn }, set: { send(.command(command.id, $0)) })) {
            Label {
              HStack(spacing: Spacing.s) {
                Text(command.item.name)
                Spacer(minLength: .zero)
                Text(command.item.keys)
                  .foregroundStyle(.secondary)
                  .accessibilityLabel(command.item.spoken)
              }
            } icon: {
              Image(systemName: command.item.symbol)
            }
          }
        }
      } header: {
        Text(state.commandsTitle)
      } footer: {
        Text(state.commandsFootnote)
      }
    }
  }

  // The keys in no part, in the catalog's groups, each to add.
  private var keysToAdd: some View {
    Section(state.addTitle) {
      ForEach(state.groups, id: \.title) { group in
        DisclosureGroup(group.title) {
          ForEach(group.rows) { row in
            adding(row)
          }
          if let new = group.new {
            Button(new) { send(.newShortcut) }
          }
        }
      }
    }
  }

  // A key in a part: its face and name, and its menu, which moves it, edits a shortcut of the person's own, or removes
  // it.
  private func placed(_ row: KeyRowEditorState.Row) -> some View {
    KeyRowEditorRow(row: row) {
      Menu {
        menuItems(row)
        if row.removable {
          Button(state.words.remove, role: .destructive) { send(.remove(row.key)) }
        }
      } label: {
        Label(state.words.move, systemImage: KeyRowSymbols.moveMenu)
          .labelStyle(.iconOnly)
      }
      .buttonStyle(.borderless)
    }
    .accessibilityAction(named: state.words.moveUp) { send(.step(row.key, -1)) }
    .accessibilityAction(named: state.words.moveDown) { send(.step(row.key, 1)) }
    .accessibilityActions {
      placeActions(row)
      if row.removable {
        Button(state.words.remove) { send(.remove(row.key)) }
      }
    }
  }

  // A key to add: its face and name, and its plus, which adds it to the middle's end, or held, the menu of the parts it
  // can go to.
  private func adding(_ row: KeyRowEditorState.Row) -> some View {
    KeyRowEditorRow(row: row) {
      Menu {
        menuItems(row)
      } label: {
        Label(state.words.add, systemImage: KeyRowSymbols.addMenu)
          .labelStyle(.iconOnly)
          .symbolRenderingMode(.multicolor)
      } primaryAction: {
        send(.place(row.key, .middle))
      }
      .buttonStyle(.borderless)
    }
    .accessibilityActions {
      placeActions(row)
    }
  }

  // A key's menu: the parts it can go to, those that don't take it now off, and Edit Shortcut… on the person's own.
  @ViewBuilder private func menuItems(_ row: KeyRowEditorState.Row) -> some View {
    ForEach(row.places, id: \.part) { place in
      Button(place.title) { send(.place(row.key, place.part)) }
        .disabled(!place.isEnabled)
    }
    if let edit = row.edit {
      Button(edit) { send(.editShortcut(row.key)) }
    }
  }

  // VoiceOver's actions that move a key to the parts that take it now.
  private func placeActions(_ row: KeyRowEditorState.Row) -> some View {
    ForEach(row.places.filter(\.isEnabled), id: \.part) { place in
      Button(place.title) { send(.place(row.key, place.part)) }
    }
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
