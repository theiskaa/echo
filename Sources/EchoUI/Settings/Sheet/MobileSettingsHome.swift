import SwiftUI

/// Settings' first page on iOS: this device's card, the Mac's own from the top of its Settings, with Edit…, which opens
/// the editor of its name by the card, as a Mac's page opens a Mac's; then a row for each section in its group, with
/// the section's icon in its colour, its name and where it stands, each opening the section's page; and the button
/// that closes Settings in the bar.
struct MobileSettingsHome: View {
  let state: MobileSettingsState
  let send: (MobileEvent) -> Void

  var body: some View {
    SheetPage(title: state.title) {
      FormGroup(look: .sheet) {
        DeviceSummaryCard(summary: state.device, inset: FormLook.sheet.rowInset) { send(.deviceName) }
      }
      .macEditor(state.deviceEditor, for: .thisMac, at: .onRow, arrowEdge: .top) { send(.settings(.editor($0))) }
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
        Button(state.close, systemImage: "xmark", role: .close) { send(.closeSettings) }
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
