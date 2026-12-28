import SwiftUI

/// A permission as a card of its own, one of two side by side: its symbol on a large tile in its colour, at the top
/// right On, Allow… or Reopen, then its name, and what it is for, or that it is off, with the rarer fix under that.
/// VoiceOver reads the name and what it is for first, so Allow… is heard after what it allows.
struct PermissionCard: View {
  let row: PermissionRowState
  let send: (SettingsEvent) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: SettingsLayout.permissionGap) {
      HStack(alignment: .top, spacing: Spacing.s) {
        IconTile(symbol: row.symbol, look: row.tint.tile, side: SettingsLayout.permissionTile)
        Spacer(minLength: .zero)
        PermissionStatus(row: row, send: send)
          .accessibilitySortPriority(-1)
      }
      Text(row.title)
        .font(Typography.settingsPermission)
        .padding(.top, SettingsLayout.permissionNameLift)
        .accessibilityAddTraits(.isHeader)
      Text(row.detail)
        .font(Typography.settingsDetail)
        .foregroundStyle(row.isWarning ? Colors.label : Colors.secondaryLabel)
      if let hint = row.hint {
        Text(hint)
          .font(Typography.settingsDetail)
          .foregroundStyle(Colors.secondaryLabel)
      }
    }
    .fixedSize(horizontal: false, vertical: true)
    .settingsCard(inset: SettingsLayout.permissionInset)
    .accessibilityElement(children: .contain)
  }
}

#if DEBUG
  #Preview("Each state, light and dark") {
    let rows = [
      PreviewStates.screenRecording, PreviewStates.accessibility,
      PreviewStates.permission(.reopen("Reopen", allow: "Allow…")), PreviewStates.accessibilityTurnedDown,
      PreviewStates.permission(.reopening("Reopening…")), PreviewStates.screenRecordingRefused,
    ]
    LightAndDark(alignment: .top) {
      VStack(spacing: SettingsLayout.cardGap) {
        ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
          PermissionCard(row: row) { _ in }
        }
      }
      .sampleSettings()
    }
  }
#endif
