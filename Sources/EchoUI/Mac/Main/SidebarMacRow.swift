import SwiftUI

/// One of the other Macs in the sidebar, as the panel lists it, on a pill row; selected while its page shows. A
/// double-click presses the button on that page. In its menu, Open comes first; Rename renames it in place; Edit Name
/// and Icon… opens the editor beside it; Forget…, last for a Mac opened from this device, asks first, as Settings does.
struct SidebarMacRow: View {
  let mac: PanelMac
  let isSelected: Bool
  let editor: MacEditorState?
  /// "Rename" and "Edit Name and Icon…", in its menu.
  let rename: String
  let editLook: String
  /// Whether Return opens it, which Open in its menu then shows; the window answers the key.
  var opensOnReturn = false
  /// Forget… in its menu, for a Mac opened from this device; nil for none.
  var forget: MacForgetState?
  /// Presses the button that opens it, on its page.
  let press: () -> Void
  let send: (MainEvent) -> Void
  // The Mac Forget… was chosen for, while its question is up.
  @State private var forgetting: RememberedMac?

  var body: some View {
    row
      .macEditing(editor, for: target, rename: rename, editLook: editLook, send: send) {
        Button(mac.open) { send(.open(id: mac.id)) }
          .keyboardShortcut(opensOnReturn ? KeyboardShortcut(.return, modifiers: []) : nil)
          .disabled(!mac.canOpen)
        Divider()
      } items: {
        if let forget {
          Divider()
          Button(forget.title, role: .destructive) { forgetting = forget.mac }
        }
      }
      .forgetQuestion($forgetting, forget: forget?.confirm ?? "") { send(.forget($0)) }
  }

  @ViewBuilder private var row: some View {
    if let editor, editor.shows(target, at: .inPlace) {
      MacRowLabel(symbol: mac.symbol, detail: mac.detail, dot: mac.dot?.color, isDimmed: mac.isDimmed) {
        MacRenameField(editor: editor) { send(.editor($0)) }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.horizontal, MainLayout.rowInset)
      .frame(height: MainLayout.rowHeight)
      .background {
        if isSelected {
          PillSelection()
        }
      }
    } else {
      SidebarRow(isSelected: isSelected) {
        send(.select(.mac(mac.id)))
      } content: {
        MacRowLabel(symbol: mac.symbol, name: mac.name, detail: mac.detail, dot: mac.dot?.color, isDimmed: mac.isDimmed)
      }
      .accessibilityHint(mac.hint ?? "")
      .simultaneousGesture(pressOnDoubleClick)
    }
  }

  // Its first click chose the row, unless it asked to leave another Mac first, whose question then has the card.
  private var pressOnDoubleClick: some Gesture {
    TapGesture(count: 2)
      .onEnded(press)
  }

  private var target: EditTarget {
    .mac(mac.id)
  }
}

#if DEBUG
  #Preview("Each kind, one selected, one renamed in place") {
    let sidebar = PreviewStates.sidebarRenaming
    VStack(spacing: MainLayout.rowGap) {
      ForEach(sidebar.macs) { mac in
        SidebarMacRow(
          mac: mac,
          isSelected: sidebar.selected == .mac(mac.id),
          editor: sidebar.editor,
          rename: sidebar.rename,
          editLook: sidebar.editLook,
          forget: sidebar.forgets[mac.id],
          press: {}
        ) { _ in }
      }
    }
    .sampleSidebar()
  }

  #Preview("Each kind, one selected, dark") {
    let sidebar = PreviewStates.sidebarHome
    VStack(spacing: MainLayout.rowGap) {
      ForEach(PreviewStates.panelVisiting.macs) { mac in
        SidebarMacRow(
          mac: mac,
          isSelected: mac.id == "studio",
          editor: nil,
          rename: sidebar.rename,
          editLook: sidebar.editLook,
          forget: sidebar.forgets[mac.id],
          press: {}
        ) { _ in }
      }
    }
    .sampleSidebar()
    .preferredColorScheme(.dark)
  }
#endif
