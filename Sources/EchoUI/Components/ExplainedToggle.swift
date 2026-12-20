import SwiftUI

/// A choice with a line under its name that says what it means, which VoiceOver reads as its hint. Its look is its
/// container's: a checkbox on the Mac's prompt and on the sheet that pairs an iPhone or iPad.
struct ExplainedToggle: View {
  let title: String
  let detail: String
  let isOn: Bool
  let change: (Bool) -> Void

  var body: some View {
    Toggle(isOn: Binding(get: { isOn }, set: { change($0) })) {
      VStack(alignment: .leading, spacing: Spacing.xxs) {
        Text(title)
        Text(detail)
          .font(Typography.caption)
          .lineSpacing(Typography.captionLeading)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }
      .multilineTextAlignment(.leading)
    }
    .accessibilityHint(detail)
  }
}

#if DEBUG
  #Preview("Unlock, off and on") {
    VStack(alignment: .leading, spacing: Spacing.s) {
      ExplainedToggle(
        title: PreviewStates.approval.unlock ?? "",
        detail: PreviewStates.approval.unlockDetail,
        isOn: false
      ) { _ in }
      ExplainedToggle(
        title: PreviewStates.approval.unlock ?? "",
        detail: PreviewStates.approval.unlockDetail,
        isOn: true
      ) { _ in }
    }
    #if os(macOS)
      .toggleStyle(.checkbox)
    #endif
    .font(Typography.small)
    .frame(width: ApprovalLayout.width)
    .padding()
  }
#endif
