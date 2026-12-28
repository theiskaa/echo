import SwiftUI

/// "✓ On": something that works.
struct OnStatus: View {
  let text: String

  var body: some View {
    HStack(spacing: Spacing.xs) {
      Image(systemName: "checkmark")
        .font(.system(size: ControlLayout.onIcon, weight: .semibold))
        .foregroundStyle(Colors.live)
        .accessibilityHidden(true)
      Text(text)
        .font(Typography.callout)
        .foregroundStyle(Colors.secondaryLabel)
    }
  }
}

#if DEBUG
  #Preview("On") {
    OnStatus(text: "On")
      .padding()
  }
#endif
