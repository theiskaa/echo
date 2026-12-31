import SwiftUI

/// Full Screen in Settings on iOS, in four groups of plain rows. Slide in from: what a finger slid in from the right
/// and from the left brings, a menu each, and the switch for the handles there. What comes in: the row that
/// opens Customize Keys, and when it all goes away. Picture: what moves it to the rest of the Mac's screen, and the
/// switch that opens Macs in full screen. Help: how it works, said again.
struct MobileFullScreenPage: View {
  let state: MobileFullScreenSettingsState
  let title: String
  let send: (SettingsSheetEvent) -> Void

  var body: some View {
    SheetPage(title: title) {
      FormGroup(title: state.sidesTitle, footnote: state.sidesFootnote, look: .sheet, rowsLead: .nothing) {
        MenuRow(row: state.right) { send(.fullScreen(.brings(.trailing, $0))) }
        MenuRow(row: state.left) { send(.fullScreen(.brings(.leading, $0))) }
        SwitchRow(row: state.handles) { send(.fullScreen(.handles($0))) }
      }
      FormGroup(title: state.comesTitle, look: .sheet, rowsLead: .nothing) {
        PageLink(page: MobileSettingsPage.customizeKeys, title: state.customize)
        MenuRow(row: state.goes) { send(.fullScreen(.goes($0))) }
      }
      FormGroup(title: state.pictureTitle, footnote: state.pictureFootnote, look: .sheet, rowsLead: .nothing) {
        MenuRow(row: state.moves) { send(.fullScreen(.moves($0))) }
        SwitchRow(row: state.opensFull) { send(.fullScreen(.opensFull($0))) }
      }
      FormGroup(title: state.helpTitle, footnote: state.teachFootnote, look: .sheet, rowsLead: .nothing) {
        ActionRow(title: state.teachAgain) { send(.fullScreen(.teachAgain)) }
      }
    }
  }
}

#if DEBUG
  #Preview("As it starts, light and dark") {
    LightAndDark {
      NavigationStack {
        MobileFullScreenPage(state: PreviewStates.mobileSettings.fullScreen, title: "Full Screen") { _ in }
      }
      .frame(width: SettingsLayout.column, height: SettingsLayout.sheetHeight)
    }
  }
#endif
