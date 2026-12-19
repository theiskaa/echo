import SwiftUI

/// The card's page for "Pair…", and for no Mac listed yet: this Mac's card for an iPhone or iPad, and the Macs found
/// nearby under it. A page taller than the card, as in the smallest window, scrolls rather than being cut off.
struct PairPage: View {
  let page: PairPageState
  let send: (MainWindowEvent) -> Void

  var body: some View {
    ViewThatFits(in: .vertical) {
      content
      ScrollView {
        content
      }
    }
  }

  private var content: some View {
    VStack(spacing: Spacing.xxxl) {
      PairCardView(card: page.card, send: send)
      NearbyMacsView(nearby: page.nearby, send: send)
    }
    .padding(Spacing.xxl)
    .frame(maxWidth: MainLayout.pairPageWidth)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }
}

#if DEBUG
  #Preview("Macs nearby, none nearby, and sharing off") {
    HStack(spacing: 0) {
      PairPage(page: PreviewStates.pairPage) { _ in }
      PairPage(page: PreviewStates.pairPageNone) { _ in }
      PairPage(page: PreviewStates.pairPageSharingOff) { _ in }
    }
    .frame(height: 640)
    .background(Colors.card)
  }

  #Preview("Macs nearby, dark") {
    PairPage(page: PreviewStates.pairPage) { _ in }
      .frame(width: 640, height: 640)
      .background(Colors.card)
      .preferredColorScheme(.dark)
  }
#endif
