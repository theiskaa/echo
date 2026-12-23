import SwiftUI

/// A permission: what it is for, or that it is off with the rarer fix under it, then On, Allow… or Reopen.
struct PermissionRow: View {
  let row: PermissionRowState
  let send: (SettingsEvent) -> Void

  var body: some View {
    FormRow(
      symbol: row.symbol,
      tint: row.tint,
      title: row.title,
      detail: row.detail,
      detailIsWarning: row.isWarning,
      hint: row.hint
    ) {
      PermissionStatus(row: row, send: send)
    }
  }
}

#if DEBUG
  #Preview("Each state") {
    FormGroup(look: .card) {
      PermissionRow(row: PreviewStates.screenRecording) { _ in }
      PermissionRow(row: PreviewStates.accessibility) { _ in }
      PermissionRow(row: PreviewStates.permission(.reopen("Reopen", allow: "Allow…"))) { _ in }
      PermissionRow(row: PreviewStates.permission(.reopening("Reopening…"))) { _ in }
      PermissionRow(row: PreviewStates.screenRecordingRefused) { _ in }
    }
    .padding()
    .frame(width: SettingsLayout.setupWidth)
  }

  #Preview("Turned down, with the hint, in the Mac's Settings, dark") {
    FormGroup(look: .card) {
      PermissionRow(row: PreviewStates.screenRecordingTurnedDown) { _ in }
      PermissionRow(row: PreviewStates.accessibilityTurnedDown) { _ in }
    }
    .padding()
    .frame(width: SettingsLayout.setupWidth)
    .background(Colors.card)
    .preferredColorScheme(.dark)
  }
#endif
