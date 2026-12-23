import SwiftUI

/// Finding the person's Mac, on iOS, under the mark that looks for it: nothing until a look has said something, then
/// the Macs found, each with Pair, over what to do where the person's own isn't there; or, with none, what to do on the
/// Mac while Echo keeps looking. What comes rises into its place, and what goes only fades. Pair takes no press for a
/// double click's time after a card came, so the second press of one never pairs a Mac that came under it.
struct FindingPage: View {
  let shown: MobileIntroductionState.Body
  /// Whether nothing plays over the page any more: until then Pair takes no press.
  let hasOpened: Bool
  let send: (MainEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dynamicTypeSize) private var textSize
  // The Macs found now, which a press asks, as Return may press a button as it was drawn before.
  @State private var found: [NearbyMacState] = []
  // When a Mac's card last came, or the opening over the page went.
  @State private var settled = ContinuousClock.now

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
    .onChange(of: Coming(macs: shown.found.map(\.id), hasOpened: hasOpened)) {
      settled = .now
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
    let canPair = found.contains { $0.id == mac && $0.canPair }
    guard canPair, hasOpened, settled.duration(to: .now) > ViewerLayout.footSettles else {
      return
    }
    send(.open(id: mac))
  }

  private var rise: some Transition {
    Motion.introductionRise(still: reduceMotion)
  }

  private struct Coming: Equatable {
    let macs: [String]
    let hasOpened: Bool
  }
}

#if DEBUG
  #Preview("One Mac, some with one that connects, and none, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.xl) {
        ForEach(PreviewStates.introductionFindings, id: \.name) { sample in
          FindingPage(shown: sample.state.body, hasOpened: true) { _ in }
        }
      }
      .frame(width: PreviewStates.phoneWidth)
      .padding()
      .background(Colors.page)
    }
  }
#endif
