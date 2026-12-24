import SwiftUI

/// Finding the person's Mac, on iOS: a row that says Echo looks, with what to do on the Mac under it once a look found
/// none; or the Macs found, a card each with Pair, over Look Again; or why Echo can't look. The first Mac found takes
/// the looking row's place, where the two fade across each other (``FindingPlace``); what else comes rises into its
/// place, and what goes only fades.
struct FindingPage: View {
  let shown: MobileIntroductionState.Body
  let send: (MainEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // The Macs found now, which a press asks, as Return may press a button as it was drawn before.
  @State private var found: [NearbyMacState] = []
  // Whose card stands where Echo looked, up to what the page showed last.
  @State private var place = FindingPlace()

  var body: some View {
    VStack(spacing: IntroductionLayout.stackedGap) {
      ForEach(shown.cards(in: place.once(showing: shown)), content: card)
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
      case .off(let off):
        FindingOff(off: off, press: send)
          .modifier(IntroductionPlace())
          .transition(rise)
      case .nothing, .looking, .pairing:
        EmptyView()
      }
    }
    .animation(Motion.introductionMove(still: reduceMotion), value: shown)
    .onChange(of: shown, initial: true) { _, now in
      found = now.found
      place = place.once(showing: now)
    }
  }

  private func card(_ row: FindingRow) -> some View {
    FindingCard(row: row, press: press)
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
  #Preview("Looking, none found, one Mac, some, one that connects, and Local Network off, light and dark") {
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
