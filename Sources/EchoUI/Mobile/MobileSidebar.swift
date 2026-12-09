import SwiftUI

/// The iPad's sidebar: its Macs, each as the Mac's sidebar draws it, "Add a Mac…", and the gear that opens Settings.
struct MobileSidebar: View {
  let state: MobileMainState
  let send: (MobileEvent) -> Void

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: MainLayout.rowGap) {
        if state.isLooking {
          LookingRow(title: state.lookingTitle)
        }
        ForEach(state.macs) { mac in
          SidebarRow(isSelected: state.selected == .mac(mac.id)) {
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
        }
        if let add = state.add {
          AddMacRow(title: add, isSelected: state.selected == .add) {
            send(.main(.select(.add)))
          }
        }
      }
      .padding(.horizontal, MainLayout.sidebarInset)
    }
    .navigationTitle(state.macsHeading)
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        Button(state.settingsTitle, systemImage: "gearshape") { send(.openSettings) }
      }
    }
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
