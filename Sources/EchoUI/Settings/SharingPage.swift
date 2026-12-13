import SwiftUI

/// Sharing: This Mac's name and icon in a group of their own with Edit…, the switches that share it and the menu of
/// what a new Mac may do, and the permissions it needs, each with where it stands. A problem comes and goes under its
/// switch in one soft step.
struct SharingPage: View {
  let state: SharingPageState
  let send: (SettingsEvent) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: SettingsLayout.partGap) {
      FormGroup(look: .card) {
        DeviceSummaryCard(
          summary: state.summary,
          inset: FormLook.card.rowInset,
          edit: { send(.editThisMac) },
          editor: ThisMacEditor(editor: state.editor, send: send)
        )
      }
      .padding(.bottom, SettingsLayout.summaryRoom)
      FormGroup(look: .card) {
        SwitchRow(row: state.share) { send(.share($0)) }
        if let problem = state.shareProblem {
          WarningRow(row: problem, send: send)
            .transition(.opacity)
        }
        MenuRow(row: state.newMacs.menu) { send(.newMacsControl(state.newMacs.control(at: $0))) }
        if let pair = state.pairCode {
          FormRow(symbol: pair.symbol, title: pair.title, detail: pair.detail) {
            Button(pair.show) { send(.showPairCode) }
              .buttonStyle(.capsule(.quiet, .small))
          }
        }
        SwitchRow(row: state.openAtLogin) { send(.openAtLogin($0)) }
        if let problem = state.openAtLoginProblem {
          WarningRow(row: problem, send: send)
            .transition(.opacity)
        }
      }
      .animation(Motion.strong(Motion.crossFade), value: state.shareProblem)
      .animation(Motion.strong(Motion.crossFade), value: state.openAtLoginProblem)
      FormGroup(title: state.permissionsTitle, look: .card) {
        ForEach(state.permissions) { permission in
          PermissionRow(row: permission, send: send)
        }
      }
    }
  }
}

#if DEBUG
  #Preview("Shared, with every permission on") {
    SharingPage(state: PreviewStates.settingsSharing) { _ in }
      .padding(SettingsLayout.columnInset)
      .frame(width: SettingsLayout.column)
      .background(Palette.settingsGround)
  }

  #Preview("With the row that pairs an iPhone or iPad, light and dark") {
    LightAndDark(alignment: .top) {
      SharingPage(state: PreviewStates.settingsSharingPairs) { _ in }
        .padding(SettingsLayout.columnInset)
        .frame(width: SettingsLayout.column)
        .background(Palette.settingsGround)
    }
  }

  #Preview("Permissions off, asked for, and reopening") {
    SharingPage(state: PreviewStates.settingsTurnedDown) { _ in }
      .padding(SettingsLayout.columnInset)
      .frame(width: SettingsLayout.column)
      .background(Palette.settingsGround)
  }

  #Preview("Sharing couldn't start, Open at login needs Applications, dark") {
    SharingPage(state: PreviewStates.settingsWarnings) { _ in }
      .padding(SettingsLayout.columnInset)
      .frame(width: SettingsLayout.column)
      .background(Palette.settingsGround)
      .preferredColorScheme(.dark)
  }

  #Preview("This Mac's name and icon being changed") {
    SharingPage(state: PreviewStates.settingsEditingThisMac) { _ in }
      .padding(SettingsLayout.columnInset)
      .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
      .background(Palette.settingsGround)
  }
#endif
