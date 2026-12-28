import SwiftUI

/// This Mac's page: its picture, its name and where it stands, with the button that changes its name and icon, the
/// switch that shares it, with any problem under it, and how a new device gets in, as two cards side by side: the code
/// that pairs an iPhone or iPad, and what a new one may do. A problem comes and goes in one soft step.
struct ThisMacPage: View {
  let state: ThisMacPageState
  let send: (SettingsEvent) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: SettingsLayout.groupGap) {
      FormGroup(look: .settings, rowsLead: .nothing) {
        ThisMacHead(state: state, send: send)
        SwitchRow(row: state.share) { send(.share($0)) }
        if let problem = state.shareProblem {
          WarningRow(row: problem, send: send)
            .problemTransition()
        }
      }
      FormGroup(title: state.newDevicesTitle, look: .settings, holdsCards: true) {
        HStack(alignment: .top, spacing: SettingsLayout.cardGap) {
          PairCard(row: state.pairCode) { send(.showPairCode) }
          NewDevicesCard(row: state.newMacs) { send(.newMacsControl($0)) }
        }
        .fixedSize(horizontal: false, vertical: true)
      }
    }
    .pageMotion(state.shareProblem)
  }
}

#if DEBUG
  #Preview("Shared, light and dark") {
    LightAndDark(alignment: .top) {
      ThisMacPage(state: PreviewStates.settingsThisMac) { _ in }
        .sampleSettings()
    }
  }

  #Preview("Sharing couldn't start, dark") {
    ThisMacPage(state: PreviewStates.settingsCantShare) { _ in }
      .sampleSettings()
      .preferredColorScheme(.dark)
  }

  #Preview("This Mac's name and icon being changed") {
    ThisMacPage(state: PreviewStates.settingsEditingThisMac) { _ in }
      .sampleSettings()
  }
#endif
