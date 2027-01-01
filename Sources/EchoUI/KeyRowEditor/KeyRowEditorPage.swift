import SwiftUI

/// Customize Keys, a page of Settings: the keys themselves, in the parts of the row they stand in, the left card's,
/// the middle's and the favorites, each with an empty place at its end while it takes another, and the right card's,
/// which stay, with the switch for the arrows; or for full screen the keys of its two sides, one beside the other. A
/// key is dragged to a new place in its part or to another part, however long it is held first, and dragged out of the
/// group it leaves the row; a tap opens its menu (``KeyMenu``), which does the same, and edits a shortcut of the
/// person's own. Under them the keys in no part, in their groups, a tap adding one to the middle's end, and New
/// Shortcut…; the Mac's commands, each with its switch for the panel shown while ⌘ is held; and Reset to Default,
/// which asks first. VoiceOver moves a key up or down its part, to another part, or off the row, from the key's
/// actions.
struct KeyRowEditorPage: View {
  let state: KeyRowEditorState
  let send: (KeyRowEditorEvent) -> Void
  @State private var asksReset = false
  // The key being dragged, whether the finger holds it still, and where the row's keys stand on the page, for the
  // system's reordering.
  @State private var drag: KeyRowEditorState.Drag?
  @State private var isHeld = false
  @State private var rowFrame = CGRect.zero
  // How often a KeyDrop has told of the key over it, which is let go once none does.
  @State private var heard = 0
  // The room the system keeps at the screen's foot and sides: a key let go over it is let go on the page.
  @State private var edges = EdgeInsets()

  var body: some View {
    // Anywhere on the page but the keys' own group is out of the row.
    KeyDrop(drop: state.droppedOut, hold: hold, send: send) { _ in
      SheetPage(title: state.title) {
        // A key let go on its own group but on no part goes back where it was, and never reaches the page under it,
        // which would take it off the row.
        KeyDrop(drop: { _ in nil }, hold: hold, send: send) { _ in
          placedKeys
            .onGeometryChange(for: CGRect.self) {
              $0.frame(in: .named(KeyReorder.page))
            } action: {
              rowFrame = $0
            }
        }
        KeyRowEditorAdd(
          title: state.addTitle,
          groups: state.groups,
          newShortcut: state.newShortcut,
          held: drag?.fromAdd,
          canMove: { state.makesRoom($0, for: drag) },
          add: { send(.move($0.key, to: .middle, before: nil)) },
          new: { send(.newShortcut) },
          places: menuItems
        )
        commands
        FormGroup(look: .sheet, rowsLead: .nothing) {
          ActionRow(title: state.reset, isDestructive: true) { asksReset = true }
        }
      }
      .onGeometryChange(for: EdgeInsets.self) {
        $0.safeAreaInsets
      } action: {
        edges = $0
      }
      .padding(footAndSides(1))
    }
    .modifier(KeyReorder(state: state, drag: $drag, isHeld: $isHeld, row: $rowFrame, heard: $heard, send: send))
    .padding(footAndSides(-1))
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
      if state.sideBySide {
        HStack(alignment: .top, spacing: .zero) {
          ForEach(state.parts, id: \.part) { part in
            placed(part)
              .frame(maxWidth: .infinity, alignment: .leading)
          }
        }
      } else {
        ForEach(state.parts, id: \.part) { part in
          placed(part)
        }
        KeyRowEditorPart(title: state.rightTitle, footnote: state.rightFootnote, own: state.right.count) {
          staying(state.right)
        }
      }
      SwitchRow(row: state.arrows) { send(.arrows($0)) }
    }
  }

  // A part with its keys, the empty place while it takes another, and under them the ones that stay.
  private func placed(_ part: KeyRowEditorState.Part) -> some View {
    let drop = { (dragged: String) in state.dropped(dragged, on: part.part, over: nil) }
    return KeyDrop(isHeld: drag != nil, drop: drop, hold: hold, send: send) { over in
      KeyRowEditorPart(
        title: part.title,
        footnote: part.footnote,
        own: part.rows.count,
        isColumn: state.sideBySide
      ) {
        ForEach(part.slots(during: drag)) { slot in
          switch slot {
          case .key(let row), .kept(let row): tile(row, in: part)
          case .empty:
            KeyPlace(isTarget: over)
              // Touched only while a key is dragged, so it takes the key and is never lifted itself.
              .allowsHitTesting(drag != nil)
          }
        }
        .movable(on: state.shelf(part.part, during: drag), isOn: state.makesRoom(part, for: drag))
      } stays: {
        if !part.stays.isEmpty {
          KeyTilesLayout(own: part.stays.count) {
            staying(part.stays)
          }
        }
      }
    }
  }

  // Keys that stay where they are.
  private func staying(_ rows: [KeyRowEditorState.Row]) -> some View {
    ForEach(rows) { row in
      KeyTile(cap: row.cap)
        .accessibilityElement()
        .accessibilityLabel(row.spoken)
    }
  }

  // A key's tile, which is dragged, opens its menu at a tap where it has one, shakes while a key is dragged that its
  // part makes room for, and which VoiceOver moves up and down its part.
  private func tile(_ row: KeyRowEditorState.Row, in part: KeyRowEditorState.Part) -> some View {
    KeyDrop(
      reach: KeyRowLayout.editorReach,
      isHeld: drag != nil,
      drop: { state.dropped($0, on: part.part, over: row.key) },
      hold: hold,
      send: send
    ) { over in
      Group {
        if row.hasMenu {
          KeyMenu {
            face(row, in: part, isTarget: over)
          } choices: {
            menuItems(row)
            removes(row)
          }
        } else {
          face(row, in: part, isTarget: over)
            .accessibilityElement()
        }
      }
      .accessibilityLabel(row.spoken)
      .accessibilityActions {
        if row.movesUp {
          Button(state.words.moveUp) { send(.step(row.key, -1)) }
        }
        if row.movesDown {
          Button(state.words.moveDown) { send(.step(row.key, 1)) }
        }
        menuItems(row)
        removes(row)
      }
    }
    .keyLift(row)
  }

  private func face(_ row: KeyRowEditorState.Row, in part: KeyRowEditorState.Part, isTarget: Bool) -> some View {
    KeyTile(cap: row.cap, isTarget: isTarget)
      .modifier(Jiggle(isOn: state.shakes(part, during: drag), isHeld: $isHeld))
      .modifier(KeyHeld(isHeld: drag?.key == row.key))
  }

  // The Mac's commands, each with its keys and its switch that puts it on the panel shown while ⌘ is held.
  @ViewBuilder private var commands: some View {
    if !state.commands.isEmpty {
      FormGroup(title: state.commandsTitle, footnote: state.commandsFootnote, look: .sheet, rowsLead: .nothing) {
        ForEach(state.commands) { command in
          FormRow(title: command.item.name) {
            HStack(spacing: Spacing.m) {
              Text(keys: command.item.keys)
                .font(Typography.rowValue)
                .foregroundStyle(Colors.secondaryLabel)
                .accessibilityHidden(true)
              Toggle(command.item.name, isOn: Binding(get: { command.isOn }, set: { send(.command(command.id, $0)) }))
                .toggleStyle(.switch)
                .labelsHidden()
                .rowSpoken(command.item.name, detail: command.item.spoken)
            }
          }
          .spokenByControl()
        }
      }
    }
  }

  // A key's menu, and VoiceOver's actions: the parts that take it now, and Edit Shortcut… on the person's own.
  @ViewBuilder private func menuItems(_ row: KeyRowEditorState.Row) -> some View {
    ForEach(row.places.filter(\.isEnabled), id: \.part) { place in
      Button(place.title) { send(.move(row.key, to: place.part, before: nil)) }
    }
    if let edit = row.edit {
      Button(edit) { send(.editShortcut(row.key)) }
    }
  }

  // The last of them for a key on the row, which takes it off.
  @ViewBuilder private func removes(_ row: KeyRowEditorState.Row) -> some View {
    if row.removable {
      Button(state.words.remove, role: .destructive) { send(.remove(row.key)) }
    }
  }

  private func footAndSides(_ times: CGFloat) -> EdgeInsets {
    EdgeInsets(top: 0, leading: times * edges.leading, bottom: times * edges.bottom, trailing: times * edges.trailing)
  }

  private func hold(_ dragged: String) {
    heard += 1
    drag = state.lifted(dragged: dragged)
    isHeld = drag != nil
  }
}

#if DEBUG
  #Preview("Full screen's sides as they come, light and dark") {
    LightAndDark {
      NavigationStack {
        KeyRowEditorPage(state: PreviewStates.sidesEditor) { _ in }
      }
      .frame(width: SettingsLayout.column, height: SettingsLayout.sheetHeight)
    }
  }

  #Preview("The row as it comes, light and dark") {
    LightAndDark {
      NavigationStack {
        KeyRowEditorPage(state: PreviewStates.keyRowEditor) { _ in }
      }
      .frame(width: SettingsLayout.column, height: SettingsLayout.sheetHeight)
    }
  }
#endif
