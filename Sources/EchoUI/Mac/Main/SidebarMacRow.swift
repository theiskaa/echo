import SwiftUI

/// One of the other Macs in the sidebar, as the panel lists it, on a pill row; selected while its page shows. A
/// double-click presses the button on that page. In its menu, Open comes first; Rename renames it in place; Edit Name
/// and Icon… opens the editor beside it; Forget…, last for a Mac opened from this device, asks first.
/// A Mac that isn't paired has Pair at the row's end, which does what a double-click does.
struct SidebarMacRow: View {
  let mac: PanelMac
  let isSelected: Bool
  /// "Pair", for a Mac that isn't paired; nil for none.
  var pair: String?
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
  /// Receives Forget… once chosen, which asks before it does it.
  let ask: (MacForgetState) -> Void
  let send: (MainEvent) -> Void
  // A sidebar out of sight is disabled, and so is one under a page over the whole window.
  @Environment(\.isEnabled) private var isEnabled
  @Environment(\.statusColor) private var status

  var body: some View {
    row
      .environment(\.splashLandsOnDot, mac.dot == .live && isEnabled)
      .macEditing(editor, for: target, rename: rename, editLook: editLook, send: send) {
        Button(mac.open) { send(.open(id: mac.id)) }
          .keyboardShortcut(opensOnReturn ? KeyboardShortcut(.return, modifiers: []) : nil)
          .disabled(!mac.canOpen)
        Divider()
      } items: {
        if let forget {
          Divider()
          Button(forget.title, role: .destructive) { ask(forget) }
        }
      }
  }

  @ViewBuilder private var row: some View {
    if let editor, editor.shows(target, at: .inPlace) {
      MacRowLabel(symbol: mac.symbol, detail: mac.detail, dot: mac.dot?.color(status: status), isDimmed: mac.isDimmed) {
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
      SidebarRow(isSelected: isSelected, choose: choose) {
        HStack(spacing: MainLayout.iconGap) {
          MacRowLabel(
            symbol: mac.symbol,
            name: mac.name,
            detail: mac.detail,
            dot: mac.dot?.color(status: status),
            isDimmed: mac.isDimmed
          )
          // Keeps the button's room in the row, which is a button itself and can't hold it.
          pairButton
            .hidden()
        }
      }
      .accessibilityHint(mac.hint ?? "")
      .simultaneousGesture(pressOnDoubleClick)
      .overlay(alignment: .trailing) {
        pairButton
          .padding(.trailing, MainLayout.rowInset)
      }
    }
  }

  @ViewBuilder private var pairButton: some View {
    if let pair {
      Button(pair) {
        choose()
        press()
      }
      .buttonStyle(.capsule(.plain, .small))
      .disabled(!mac.canOpen)
      .accessibilityValue(mac.name)
    }
  }

  private func choose() {
    send(.select(.mac(mac.id)))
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
          press: {},
          ask: { _ in }
        ) { _ in }
      }
    }
    .sampleSidebar()
  }

  #Preview("Nearby and not paired, one selected, one being opened, light and dark") {
    let sidebar = PreviewStates.sidebarNearby
    LightAndDark {
      VStack(spacing: MainLayout.rowGap) {
        ForEach(sidebar.nearby) { mac in
          SidebarMacRow(
            mac: mac,
            isSelected: mac.id == sidebar.nearby[0].id,
            pair: sidebar.pairMac,
            editor: nil,
            rename: sidebar.rename,
            editLook: sidebar.editLook,
            press: {},
            ask: { _ in }
          ) { _ in }
        }
      }
      .sampleSidebar()
    }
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
          press: {},
          ask: { _ in }
        ) { _ in }
      }
    }
    .sampleSidebar()
    .preferredColorScheme(.dark)
  }
#endif
