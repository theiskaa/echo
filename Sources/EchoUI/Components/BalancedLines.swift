import SwiftUI

/// Words on as few lines as their room takes, each about as long as the others, so the last never holds a word or two
/// alone. It is as wide as its longest line.
struct BalancedLines: Layout {
  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    guard let words = subviews.first else {
      return .zero
    }
    let whole = words.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
    // Half the longest line is always too narrow for words that take two, and fewer than ten steps find the width.
    var (narrow, wide) = (whole.width / 2, whole.width)
    while wide - narrow > 1 {
      let width = (narrow + wide) / 2
      let height = words.sizeThatFits(ProposedViewSize(width: width, height: nil))
        .height
      (narrow, wide) = height > whole.height ? (width, wide) : (narrow, width)
    }
    return words.sizeThatFits(ProposedViewSize(width: wide.rounded(.up), height: nil))
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    subviews.first?
      .place(at: bounds.origin, proposal: ProposedViewSize(width: bounds.width, height: nil))
  }
}

#if DEBUG
  #Preview("One line, and two where the second would hold a word") {
    VStack(spacing: Spacing.l) {
      ForEach([PreviewStates.matched, PreviewStates.ended], id: \.title) { message in
        BalancedLines {
          Text(message.body)
            .font(Typography.body)
        }
        .frame(width: ViewerLayout.messageWidth)
      }
    }
    .multilineTextAlignment(.center)
    .sampleOver(Colors.card)
  }
#endif
