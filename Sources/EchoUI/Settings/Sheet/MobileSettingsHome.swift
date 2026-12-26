import SwiftUI

/// Settings' first page on iOS: this device's name, changed where it stands (``DeviceNameRow``), with who sees it under
/// it; then one group, a row for each section, with the section's icon in its colour, its name and where it stands,
/// each opening the section's page, and Files' menu after them, with what it is for under the group; the switch for
/// haptics, where the device plays them, and Save Energy's with what it does under them; Start in Control's, the same;
/// the app's name, version and a line on it at the foot (``SettingsFoot``); and the button that closes Settings in the
/// bar.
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
      FormGroup(footnote: state.filesFootnote, look: .sheet, rowsLead: .icon) {
        ForEach(state.sections) { row in
          PageLink(
            page: MobileSettingsPage.section(row.section),
            symbol: row.section.symbol,
            icon: row.section.tile,
            title: row.title,
            value: row.value
          )
        }
        MenuRow(row: state.files) { send(.sentFiles($0)) }
      }
      FormGroup(footnote: state.saveEnergyNote, look: .sheet, rowsLead: .icon) {
        if let haptics = state.haptics {
          SwitchRow(row: haptics) { send(.haptics($0)) }
        }
        SwitchRow(row: state.saveEnergy) { send(.settings(.picture(.saveEnergy($0)))) }
      }
      FormGroup(footnote: state.startInControlNote, look: .sheet, rowsLead: .icon) {
        SwitchRow(row: state.startInControl) { send(.settings(.startInControl($0))) }
      }
      SettingsFoot(title: state.aboutTitle, note: state.aboutNote)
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
      .frame(width: SettingsLayout.column, height: SettingsLayout.sheetHeight)
    }
  }
#endif
