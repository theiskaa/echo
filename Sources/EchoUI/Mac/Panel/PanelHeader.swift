import SwiftUI

/// The panel's first row: Share this Mac, what that means now, and its switch.
struct PanelHeader: View {
  let title: String
  let detail: String
  let isOn: Bool
  let isEnabled: Bool
  let share: (Bool) -> Void

  var body: some View {
    HStack(spacing: Spacing.m) {
      VStack(alignment: .leading, spacing: Typography.lineGap) {
        Text(title)
          .font(Typography.headline)
        Text(detail)
          .font(Typography.caption)
          .foregroundStyle(Colors.secondaryLabel)
      }
      // Left to the switch, which says them itself, so VoiceOver comes to them once.
      .accessibilityHidden(true)
      Spacer(minLength: 0)
      Toggle(title, isOn: Binding(get: { isOn }, set: { share($0) }))
        .toggleStyle(.switch)
        .controlSize(.small)
        .labelsHidden()
        .rowSpoken(title, detail: detail)
        .disabled(!isEnabled)
    }
    .padding(.vertical, PanelLayout.headerPadding)
    .padding(.horizontal, PanelLayout.rowPadding)
  }
}

#if DEBUG
  #Preview("On") {
    let panel = PreviewStates.panelInUse
    PanelHeader(title: panel.shareTitle, detail: panel.shareDetail, isOn: panel.isSharing, isEnabled: true) { _ in }
      .frame(width: PanelLayout.width)
  }
#endif
