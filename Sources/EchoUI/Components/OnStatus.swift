import SwiftUI

/// "✓ On": a permission or a way of finding Macs that works; or "On" alone, as System Settings says it.
struct OnStatus: View {
  let text: String
  /// Whether the green tick stands before the word.
  var ticked = true

  var body: some View {
    HStack(spacing: Spacing.xs) {
      if ticked {
        Image(systemName: "checkmark")
          .font(.system(size: ControlLayout.onIcon, weight: .semibold))
          .foregroundStyle(Palette.live)
      }
      Text(text)
        .font(Typography.callout)
        .foregroundStyle(.secondary)
    }
  }
}

#if DEBUG
  #Preview("On") {
    OnStatus(text: "On")
      .padding()
  }
#endif
