import SwiftUI

/// "✓ On": something that works; "On" alone, as System Settings says it; or the tick alone.
struct OnStatus: View {
  var text: String?
  /// The tick's colour; nil for none.
  var tick: Color? = Colors.live

  var body: some View {
    HStack(spacing: Spacing.xs) {
      if let tick {
        Image(systemName: "checkmark")
          .font(.system(size: ControlLayout.onIcon, weight: .semibold))
          .foregroundStyle(tick)
          .accessibilityHidden(true)
      }
      if let text {
        Text(text)
          .font(Typography.callout)
          .foregroundStyle(.secondary)
      }
    }
  }
}

#if DEBUG
  #Preview("On, with a tick of each colour, and alone") {
    HStack(spacing: Spacing.xl) {
      OnStatus(text: "On")
      OnStatus(text: "On", tick: Colors.label)
      OnStatus(text: "On", tick: nil)
      OnStatus(tick: Colors.label)
    }
    .padding()
  }
#endif
