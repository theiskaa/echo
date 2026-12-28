import SwiftUI

/// What is under way, such as "Reopening…", after a spinner: where a row's buttons or a card's status were.
struct WorkingStatus: View {
  let text: String

  var body: some View {
    HStack(spacing: Spacing.s) {
      ProgressView()
        .controlSize(.small)
      Text(text)
        .font(Typography.small)
        .foregroundStyle(Colors.secondaryLabel)
    }
  }
}

#if DEBUG
  #Preview("Reopening") {
    WorkingStatus(text: "Reopening…")
      .padding()
  }
#endif
