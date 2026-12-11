import SwiftUI

/// Customize Keys, a page of Settings: the row as it lays out at the window's width, its touches off, with a line
/// saying whether its middle scrolls there; the left card's keys, the middle's and More's, each ready to drag into a
/// new order or remove, with a menu that moves it to another part; More, which stays, and the switch for the arrows;
/// the keys in no part, in their groups, each with a plus that adds it to the middle and, held, a menu of the parts it
/// can go to; and Reset to Default, which asks first. VoiceOver moves a key up or down its part, to another part, or
/// off the row, from the key's actions.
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
          Text(mode == .fits ? state.fits : state.scrolls)
        }
      }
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
      Section {
        ForEach(state.right) { row in
          KeyRowEditorRow(row: row)
        }
        Toggle(state.arrows.title, isOn: Binding(get: { state.arrows.isOn }, set: { send(.arrows($0)) }))
      } header: {
        Text(state.rightTitle)
      } footer: {
        Text(state.rightFootnote)
      }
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
      Section {
        Button(state.reset.title, role: .destructive) { asksReset = true }
      }
    }
    // Always ready to move and remove, in iOS's grouped look on the page's ground, as Settings' pages stand on it.
    .scrollContentBackground(.hidden)
    .background(Palette.page)
    #if os(iOS)
      .listStyle(.insetGrouped)
      .environment(\.editMode, .constant(.active))
    #endif
    .sheetPageTitle(state.title)
    .confirmationDialog(state.reset.question, isPresented: $asksReset, titleVisibility: .visible) {
      Button(state.reset.confirm, role: .destructive) { send(.reset) }
      Button(state.reset.cancel, role: .cancel) {}
    } message: {
      Text(state.reset.message)
    }
    .animation(Motion.strong(Motion.crossFade), value: state.parts)
  }

  // A key in a part: its face and name, and its menu, which moves it, edits a shortcut of the person's own, or removes
  // it.
  private func placed(_ row: KeyRowEditorState.Row) -> some View {
    KeyRowEditorRow(row: row) {
      Menu {
        places(row)
        if let edit = row.edit, case .shortcut(let id) = row.key {
          Button(edit) { send(.editShortcut(id)) }
        }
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
      ForEach(row.places.filter(\.isEnabled), id: \.part) { place in
        Button(place.title) { send(.place(row.key, place.part)) }
      }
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
        places(row)
        if let edit = row.edit, case .shortcut(let id) = row.key {
          Button(edit) { send(.editShortcut(id)) }
        }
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
      ForEach(row.places.filter(\.isEnabled), id: \.part) { place in
        Button(place.title) { send(.place(row.key, place.part)) }
      }
    }
  }

  @ViewBuilder private func places(_ row: KeyRowEditorState.Row) -> some View {
    ForEach(row.places, id: \.part) { place in
      Button(place.title) { send(.place(row.key, place.part)) }
        .disabled(!place.isEnabled)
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
