import SwiftUI

/// Macs in Settings on iOS: the paired Macs in the Mac's own list (``MacList``), each with its icon, its name and its
/// address, opening a page of its own, or what the list says with none; Add a Mac… as the list's last row, its plus on
/// the Macs' round tile, which closes Settings and opens the sheet for adding a Mac; why the last Forget failed under
/// them, should it have; and Files, where files sent or pasted go on every Mac, with what it is for under it. A Mac
/// forgotten leaves in one soft step.
struct MobileMacsPage: View {
  let state: MobileMacsSettingsState
  let title: String
  let send: (SettingsSheetEvent) -> Void

  var body: some View {
    SheetPage(title: title) {
      MacList(list: state.list, look: .sheet) { mac in
        PageLink(
          page: MobileSettingsPage.mac(mac.id),
          symbol: mac.symbol,
          isDevice: true,
          title: mac.name,
          detail: mac.detail
        )
      } foot: {
        ActionRow(symbol: "plus", isDevice: true, title: state.add) { send(.addMac) }
      }
      FormGroup(footnote: state.sentFilesFootnote, look: .sheet) {
        MenuRow(row: state.sentFiles) { send(.sentFiles($0)) }
      }
    }
    .animation(Motion.strong(Motion.crossFade), value: state.list)
  }
}

#if DEBUG
  #Preview("Two Macs, and none, dark") {
    HStack(spacing: 0) {
      ForEach([PreviewStates.mobileSettings.macs, PreviewStates.mobileSettingsNoMacs.macs], id: \.list.macs.count) {
        macs in
        NavigationStack {
          MobileMacsPage(state: macs, title: "Macs") { _ in }
        }
        .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
      }
    }
    .preferredColorScheme(.dark)
  }
#endif
