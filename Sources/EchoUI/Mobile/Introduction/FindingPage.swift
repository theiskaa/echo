import SwiftUI

/// Finding the person's Mac, on iOS: a row that says Echo looks, with what to do on the Mac under it once a look found
/// none; or the Macs found, a card each with Pair, over Look Again. The first Mac takes the looking row's place, where
/// the two fade across each other; what else comes rises into its place, and what goes only fades.
struct FindingPage: View {
  let shown: MobileIntroductionState.Body
  let send: (MainEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // The Macs found now, which a press asks, as Return may press a button as it was drawn before.
  @State private var found: [NearbyMacState] = []

  var body: some View {
    VStack(spacing: IntroductionLayout.stackedGap) {
      if let first = shown.cards.first {
        card(first)
      }
      ForEach(shown.cards.dropFirst(), content: card)
      switch shown {
      case .looking(_, let help?):
        FindingHelp(help: help)
          .modifier(IntroductionPlace())
          .transition(rise)
      case .found(_, _, _, let question, let look):
        FindingAgain(question: question, look: look) { send(.lookAgain) }
          .geometryGroup()
          .modifier(IntroductionPlace())
          .transition(rise)
      case .nothing, .looking, .pairing:
        EmptyView()
      }
    }
    .animation(Motion.introductionMove(still: reduceMotion), value: shown)
    .onChange(of: shown.found, initial: true) { _, macs in
      found = macs
    }
  }

  private func card(_ face: FindingCard.Face) -> some View {
    FindingCard(face: face, press: press)
      // Words that change while the card still moves go with it, rather than wait where it ends.
      .geometryGroup()
      .modifier(IntroductionPlace())
      .transition(rise)
  }

  private func press(_ mac: NearbyMacState) {
    if found.contains(where: { $0.id == mac.id && $0.canPair }) {
      send(.open(id: mac.id))
    }
  }

  private var rise: some Transition {
    Motion.introductionRise(still: reduceMotion)
  }
}

#if DEBUG
  #Preview("Looking, none found, one Mac, some, and one that connects, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.xl) {
        ForEach(PreviewStates.introductionFindings, id: \.name) { sample in
          FindingPage(shown: sample.state.body) { _ in }
        }
      }
      .frame(width: PreviewStates.phoneWidth)
      .padding()
      .background(Colors.page)
    }
  }
#endif
