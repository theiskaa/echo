import SwiftUI

/// A problem as its own row under the row it belongs to in the Mac's Settings: a warning, what is wrong, and the step
/// that fixes it.
struct WarningRow: View {
  let row: WarningRowState
  let send: (SettingsEvent) -> Void

  var body: some View {
    HStack(spacing: Spacing.s) {
      Image(systemName: "exclamationmark.triangle.fill")
        .foregroundStyle(Colors.waiting)
        .accessibilityHidden(true)
      Text(row.text)
        .fixedSize(horizontal: false, vertical: true)
      Spacer(minLength: SettingsLayout.rowGap)
      if let action = row.action {
        Button(action.title) { send(action.event) }
          .buttonStyle(.capsule(.quiet, .small))
      }
    }
    .font(Typography.settingsDetail)
    .padding(SettingsLayout.problemInset)
    .accessibilityElement(children: .contain)
  }
}

#if DEBUG
  #Preview("Under Open at login") {
    FormGroup(look: .settings, rowsLead: .nothing) {
      SwitchRow(row: PreviewStates.settingsLoginProblem.openAtLogin) { _ in }
      WarningRow(row: PreviewStates.openAtLoginProblem) { _ in }
    }
    .sampleSettings()
  }
#endif
