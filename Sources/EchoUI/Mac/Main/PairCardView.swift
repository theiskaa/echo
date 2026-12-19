import SwiftUI

/// This Mac's card on the pair page: the iPhone and iPad, the title and line, and the button that brings up the code.
struct PairCardView: View {
  let card: PairCardState
  let send: (MainWindowEvent) -> Void

  var body: some View {
    VStack(spacing: Spacing.l) {
      PairCodeCard(title: card.title, line: card.line)
      if let action = card.action {
        Button(action.title) { send(action.event) }
          .buttonStyle(.capsule(.primary, .large))
      }
    }
  }
}

#if DEBUG
  #Preview("Show Code, and sharing off") {
    HStack(alignment: .top, spacing: 0) {
      PairCardView(card: PreviewStates.pairCard) { _ in }
      PairCardView(card: PreviewStates.pairCardSharingOff) { _ in }
    }
    .padding(Spacing.xxl)
    .background(Colors.card)
  }
#endif
