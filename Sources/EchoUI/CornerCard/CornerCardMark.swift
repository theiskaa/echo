import SwiftUI

/// What the corner card's words are led by: how far files have come, or how it ended. It grows with the words, up to
/// the largest text the card shows.
struct CornerCardMark: View {
  let mark: CornerCardState.Mark
  let progress: Double?
  @ScaledMetric(relativeTo: .headline) private var side = CornerCardLayout.symbol

  var body: some View {
    symbol
      .font(Typography.headline)
      .frame(width: side, height: side)
  }

  @ViewBuilder private var symbol: some View {
    switch mark {
    case .offered:
      Image(systemName: "arrow.down.circle.fill")
        .foregroundStyle(Colors.acting)
    case .going:
      if let progress = progress {
        ProgressRing(value: progress)
      } else {
        ProgressView()
          .controlSize(.mini)
      }
    case .done:
      Image(systemName: "checkmark.circle.fill")
        .foregroundStyle(Colors.live)
    case .problem:
      Image(systemName: "exclamationmark.triangle.fill")
        .foregroundStyle(Colors.waiting)
    }
  }
}

#if DEBUG
  #Preview("Going, done and not sent") {
    HStack(spacing: Spacing.l) {
      ForEach([PreviewStates.sendingOne, PreviewStates.offeredToBring, PreviewStates.transferNotSent], id: \.line) {
        CornerCardMark(mark: $0.mark, progress: $0.progress)
      }
    }
    .padding()
  }
#endif
