import SwiftUI

/// Picture: how the other Mac's screen shows here, with the rows the front end has: the Mac's switch for the stats,
/// and, on a device that saves while it shows a Mac, Save Energy with what it does under it. Its groups take the look
/// of where the page stands: the Mac's Settings' own there, the sheet's in Settings on iOS.
struct PicturePage: View {
  let state: PicturePageState
  /// The look of its groups.
  var look = FormLook.card
  let send: (SettingsEvent) -> Void
  /// Receives Save Energy turned on or off, where the page has it.
  var saveEnergy: (Bool) -> Void = { _ in }

  var body: some View {
    if let showStats = state.showStats {
      FormGroup(title: state.title, look: look) {
        SwitchRow(row: showStats) { send(.showStats($0)) }
      }
    }
    if let row = state.saveEnergy {
      FormGroup(footnote: state.saveEnergyNote, look: look, rowsLead: row.symbol != nil ? .tile : .nothing) {
        SwitchRow(row: row, set: saveEnergy)
      }
    }
  }
}

#if DEBUG
  #Preview("Stats off") {
    PicturePage(state: PreviewStates.settingsPicture) { _ in }
      .padding(SettingsLayout.columnInset)
      .frame(width: SettingsLayout.column)
      .background(Palette.settingsGround)
  }

  #Preview("Save Energy on a sheet's page, light and dark") {
    LightAndDark(alignment: .top) {
      VStack {
        PicturePage(state: PreviewStates.mobileSettings.picture, look: .sheet) { _ in }
      }
      .padding(SettingsLayout.columnInset)
      .frame(width: SettingsLayout.column)
      .background(Palette.page)
    }
  }
#endif
