import SwiftUI

/// Permissions: what Echo needs from macOS, each as a card with what it is for and where it stands, side by side;
/// under them that Echo couldn't reopen; and, while one can be allowed, how one is turned on, in numbered steps. A
/// card that grows, as one asked for and still off, moves what is under it in one soft step.
struct SettingsPermissionsPage: View {
  let state: PermissionsPageState
  let send: (SettingsEvent) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: SettingsLayout.groupGap) {
      FormGroup(title: state.title, look: .settings, holdsCards: true) {
        VStack(spacing: SettingsLayout.cardGap) {
          HStack(alignment: .top, spacing: SettingsLayout.cardGap) {
            ForEach(state.permissions) { permission in
              PermissionCard(row: permission, send: send)
            }
          }
          .fixedSize(horizontal: false, vertical: true)
          if let problem = state.problem {
            WarningRow(row: problem, send: send)
              .settingsCard(inset: .zero)
              .problemTransition()
          }
        }
      }
      if !state.steps.isEmpty {
        FormGroup(title: state.stepsTitle, footnote: state.stepsNote, look: .settings, rowsLead: .nothing) {
          TurnOnSteps(steps: state.steps)
        }
        .problemTransition()
      }
    }
    .pageMotion(state)
  }
}

#if DEBUG
  #Preview("One on and one off, light and dark") {
    LightAndDark(alignment: .top) {
      SettingsPermissionsPage(state: PreviewStates.settingsPermissions) { _ in }
        .sampleSettings()
    }
  }

  #Preview("Asked for, and still off") {
    SettingsPermissionsPage(state: PreviewStates.settingsTurnedDown) { _ in }
      .sampleSettings()
  }

  #Preview("Both on, and Echo couldn't reopen") {
    VStack(spacing: Spacing.xl) {
      SettingsPermissionsPage(state: PreviewStates.settingsAllowed) { _ in }
      SettingsPermissionsPage(state: PreviewStates.settingsReopenFailed) { _ in }
    }
    .sampleSettings()
  }
#endif
