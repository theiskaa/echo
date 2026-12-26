import SwiftUI

/// Picture, in the Mac's Settings: how the other Mac's screen shows here. The stats as they look over a picture, over
/// the switch that shows them, then Save Energy in a group of its own, with the frames a second it saves.
struct PicturePage: View {
  let state: PicturePageState
  /// Receives each switch turned on or off.
  let send: (PictureEvent) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: SettingsLayout.groupGap) {
      FormGroup(look: .settings, rowsLead: .nothing) {
        StatsSample(lines: state.stats, isOn: state.showStats.isOn)
        SwitchRow(row: state.showStats) { send(.showStats($0)) }
      }
      FormGroup(title: state.energyTitle, footnote: state.saveEnergyNote, look: .settings, rowsLead: .icon) {
        SaveEnergyRow(state: state) { send(.saveEnergy($0)) }
      }
    }
  }
}

#if DEBUG
  #Preview("Stats off, and on, light and dark") {
    let shown = PreviewStates.variant(PreviewStates.settingsPicture) { $0.showStats.isOn = true }
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.xl) {
        PicturePage(state: PreviewStates.settingsPicture) { _ in }
        PicturePage(state: shown) { _ in }
      }
      .sampleSettings()
    }
  }
#endif
