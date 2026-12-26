import SwiftUI

/// General: Echo's version with Check Now, whether it checks for updates by itself, the status colour, with where it
/// shows over the colours to choose from, and whether Echo opens at login, with any problem under that.
struct GeneralPage: View {
  let state: GeneralPageState
  let send: (SettingsEvent) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: SettingsLayout.groupGap) {
      FormGroup(footnote: state.updatesNote, look: .settings, rowsLead: .nothing) {
        PageHead(title: state.version, detail: state.note) {
          AppIconArt(side: SettingsLayout.headIcon)
        } ending: {
          if let check = state.check {
            Button(check) { send(.checkForUpdates) }
              .buttonStyle(.capsule(.quiet, .small))
          }
        }
        if let checksForUpdates = state.checksForUpdates {
          SwitchRow(row: checksForUpdates) { send(.checksForUpdates($0)) }
        }
      }
      FormGroup(title: state.statusColor.title, look: .settings, rowsLead: .nothing) {
        StatusColorCard(state: state.statusColor) { send(.statusColor($0)) }
      }
      FormGroup(title: state.startupTitle, look: .settings, rowsLead: .nothing) {
        SwitchRow(row: state.openAtLogin) { send(.openAtLogin($0)) }
        if let problem = state.openAtLoginProblem {
          WarningRow(row: problem, send: send)
            .problemTransition()
        }
      }
    }
    .pageMotion(state.openAtLoginProblem)
  }
}

#if DEBUG
  #Preview("With updates, light and dark") {
    LightAndDark(alignment: .top) {
      GeneralPage(state: PreviewStates.settingsGeneral) { _ in }
        .sampleSettings()
    }
  }

  #Preview("Open at login needs Applications") {
    GeneralPage(state: PreviewStates.settingsLoginProblem) { _ in }
      .sampleSettings()
  }
#endif
