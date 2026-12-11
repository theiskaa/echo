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
        if state.isLooking {
          LookingRow(title: state.lookingTitle)
        }
        ForEach(state.macs) { mac in
          SidebarRow(isSelected: chosen == .mac(mac.id)) {
            send(.main(.select(.mac(mac.id))))
          } content: {
            MacRowLabel(
              symbol: mac.symbol,
              name: mac.name,
              detail: mac.detail,
              dot: mac.dot?.color,
              isDimmed: mac.isDimmed
            )
          }
          .contextMenu {
            if let paired = state.menu.macs[mac.id] {
              Button(state.menu.rename) { send(.main(.edit(.mac(mac.id), .onRow))) }
              Button(state.menu.forget, role: .destructive) { forgetting = paired }
            }
          }
          .macEditor(state.editor, for: .mac(mac.id), at: .onRow, arrowEdge: .trailing) {
            send(.settings(.editor($0)))
          }
        }
        if let add = state.add {
          AddMacRow(title: add, isSelected: chosen == .add) {
            send(.main(.select(.add)))
          }
        }
      }
      .padding(.horizontal, MainLayout.sidebarInset)
    }
    .forgetQuestion($forgetting, forget: state.menu.forget) { send(.settings($0)) }
    .navigationTitle(state.macsHeading)
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        Button(state.settingsTitle, systemImage: "gearshape") { send(.openSettings) }
      }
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
