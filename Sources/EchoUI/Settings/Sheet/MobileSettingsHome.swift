import SwiftUI

/// Settings' first page on iOS: this device's name, changed where it stands (``DeviceNameRow``), with who sees it under
/// it; then a row for each section in its group, with the section's icon in its colour, its name and where it stands,
/// each opening the section's page; and the button that closes Settings in the bar.
struct MobileSettingsHome: View {
  let state: MobileSettingsState
  let send: (SettingsSheetEvent) -> Void

  var body: some View {
    SheetPage(title: state.title) {
      FormGroup(footnote: state.device.footnote, look: .sheet) {
        DeviceNameRow(
          state: state.device,
          begin: { send(.deviceName) },
          change: { send(.settings(.editor(.name($0)))) },
          end: { send(.settings(.editor($0 ? .save : .cancel))) }
        )
      }
      ForEach(state.sections, id: \.first?.section) { group in
        FormGroup(look: .sheet, rowsLead: .icon) {
          ForEach(group) { row in
            PageLink(
              page: MobileSettingsPage.section(row.section),
              symbol: row.section.symbol,
              icon: row.section.tile,
              title: row.title,
              value: row.value,
              badge: row.badge
            )
          }
        }
      }
    }
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        Button(state.close, systemImage: "xmark", role: .close) { send(.close) }
      }
    }
  }
}

#if DEBUG
  #Preview("Every section, light and dark") {
    LightAndDark {
      NavigationStack {
        MobileSettingsHome(state: PreviewStates.mobileSettings) { _ in }
      }
      .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
    }
  }
#endif
