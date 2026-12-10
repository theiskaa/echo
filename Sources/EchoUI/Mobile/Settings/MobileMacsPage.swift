import SwiftUI

/// Macs in Settings on iOS: the paired Macs, each with its icon, its name and its address, opening a page of its own,
/// or what the list says with none; why the last Forget failed under them, should it have; and Add a Mac… on a group
/// of its own, which closes Settings on the page for adding a Mac. A Mac forgotten leaves in one soft step.
struct MobileMacsPage: View {
  let state: MobileMacsSettingsState
  let title: String
  let send: (MobileEvent) -> Void

  var body: some View {
    SheetPage(title: title) {
      FormGroup(title: state.list.title, footnote: state.list.footnote, look: .page) {
        if state.list.macs.isEmpty {
          NoteRow(text: state.list.empty)
        }
        ForEach(state.list.macs) { mac in
          PageLink(page: MobileSettingsPage.mac(mac.id), symbol: mac.symbol, title: mac.name, detail: mac.detail)
        }
      }
      FormGroup(look: .page) {
        Button {
          send(.addMac)
        } label: {
          FormRow(symbol: "plus", title: state.add) {}
            .foregroundStyle(Color.accentColor)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowButtonStyle(isLit: false, radius: .zero))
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
