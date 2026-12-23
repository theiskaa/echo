import SwiftUI

/// Finding the person's Mac, on iOS, under the mark that looks for it: nothing until a look has said something, then
/// the Macs found, each with Pair, over what to do where the person's own isn't there; or, with none, what to do on the
/// Mac while Echo keeps looking. What comes rises into its place, and what goes only fades.
struct FindingPage: View {
  let shown: MobileIntroductionState.Body
  let send: (MainEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dynamicTypeSize) private var textSize
  // The Macs found now, which a press asks, as Return may press a button as it was drawn before.
  @State private var found: [NearbyMacState] = []

  var body: some View {
    ZStack(alignment: .top) {
      switch shown {
      case .found(let macs, let pair, let takesReturn, let notHere, let look):
        VStack(spacing: IntroductionLayout.stackedGap) {
          ForEach(macs) { mac in
            FindingCard(mac: mac, pair: pair, takesReturn: takesReturn) { press(mac.id) }
              .transition(rise)
          }
          otherwise(notHere, look: look)
        }
        .transition(rise)
      case .noneYet(let steps):
        MacSteps(steps: steps, ground: Colors.introductionCard)
          .transition(rise)
      case .nothing, .onMac, .pairing:
        EmptyView()
      }
    }
    .animation(reduceMotion ? Motion.reduced : Motion.introductionMove, value: shown)
    .onChange(of: shown.found, initial: true) { _, macs in
      found = macs
    }
  }

  // What to do where the person's own Mac isn't listed, with Look Again beside the words, or under them where text is
  // at an accessibility size.
  private func otherwise(_ words: String, look: LookAgainState) -> some View {
    otherwiseLayout {
      Text(words)
        .font(Typography.small)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
      LookAgainButton(look: look, size: .small) { send(.lookAgain) }
    }
    .padding(IntroductionLayout.notHereInset)
  }

  private var otherwiseLayout: AnyLayout {
    textSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.m))
      : AnyLayout(HStackLayout(spacing: Spacing.m))
  }

  private func press(_ mac: String) {
    if found.contains(where: { $0.id == mac && $0.canPair }) {
      send(.open(id: mac))
    }
  }

  private var rise: some Transition {
    Motion.introductionRise(still: reduceMotion)
  }
}

#if DEBUG
  #Preview("One Mac, some with one that connects, and none, light and dark") {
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
