import SwiftUI

/// Full Screen in Settings on iOS, in three groups of plain rows. At the sides: the row that opens Customize Keys for
/// them, which side has the tools, where the handle that brings both stands, and when they go away. Picture: what moves
/// it to the rest of the Mac's screen, and the switch that opens Macs in full screen. Help: how it works, said again.
struct MobileFullScreenPage: View {
  let state: MobileFullScreenSettingsState
  let title: String
  let send: (SettingsSheetEvent) -> Void

  var body: some View {
    SheetPage(title: title) {
      FormGroup(title: state.sidesTitle, footnote: state.sidesFootnote, look: .sheet, rowsLead: .nothing) {
        PageLink(page: MobileSettingsPage.customizeKeys(.sides), title: state.customize)
        MenuRow(row: state.tools) { send(.fullScreen(.tools($0))) }
        MenuRow(row: state.handle) { send(.fullScreen(.handle($0))) }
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
