import SwiftUI

/// The sidebar on iOS: its Macs, each as the Mac's sidebar draws it, "Add a Mac…", and the gear that opens Settings.
/// A paired Mac's row, held, opens a menu, as a right-click does on the Mac: Rename… opens the Mac's own editor of its
/// name and icon beside the row, and Forget asks first, as in Settings. One column wide, no row is drawn chosen
/// (``MobileMainState/chosenRow(oneColumn:)``).
struct MobileSidebar: View {
  let state: MobileMainState
  /// Whether the window is one column wide, the list alone in front of the pages.
  var oneColumn = false
  let send: (MobileEvent) -> Void
  // The Mac whose Forget was tapped in its row's menu, while its question is up.
  @State private var forgetting: RememberedMac?

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: MainLayout.rowGap) {
        if let looking = state.home.looking {
          LookingRow(title: looking)
        }
        if let open = state.home.openNow {
          row(open.id, symbol: open.symbol, name: open.name, detail: open.line, dot: nil, isDimmed: false)
        }
        ForEach(state.home.macs) { mac in
          row(mac.id, symbol: mac.symbol, name: mac.name, detail: mac.line, dot: mac.dot, isDimmed: mac.isDimmed)
        }
        AddMacRow(title: state.home.add, isSelected: chosen == .add) {
          send(.main(.select(.add)))
        }
      }
      .padding(.horizontal, MainLayout.sidebarInset)
    }
    .forgetQuestion($forgetting, forget: state.home.menu.forget) { send(.settings($0)) }
    .navigationTitle(state.home.title)
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        Button(state.home.settings, systemImage: "gearshape") { send(.openSettings) }
      }
    }
  }

  private func row(
    _ id: String,
    symbol: String,
    name: String,
    detail: String,
    dot: PanelMac.Dot?,
    isDimmed: Bool
  ) -> some View {
    SidebarRow(isSelected: chosen == .mac(id)) {
      send(.main(.select(.mac(id))))
    } content: {
      MacRowLabel(symbol: symbol, name: name, detail: detail, dot: dot?.color, isDimmed: isDimmed)
    }
    .contextMenu {
      if let paired = state.home.menu.macs[id] {
        Button(state.home.menu.rename) { send(.main(.edit(.mac(id), .onRow))) }
        Button(state.home.menu.forget, role: .destructive) { forgetting = paired }
      }
    }
    .macEditor(state.home.editor, for: .mac(id), at: .onRow, arrowEdge: .trailing) {
      send(.settings(.editor($0)))
    }
  }

  private var chosen: SidebarItem? {
    state.chosenRow(oneColumn: oneColumn)
  }
}

#if DEBUG
  #Preview("Macs, and looking") {
    HStack(alignment: .top, spacing: 0) {
      ForEach(PreviewStates.mobileMains, id: \.name) { sample in
        MobileSidebar(state: sample.state) { _ in }
          .frame(width: MainLayout.sidebarWidth)
      }
    }
  }
#endif
