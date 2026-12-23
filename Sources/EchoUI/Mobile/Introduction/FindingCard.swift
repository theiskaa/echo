import SwiftUI

/// A card of the page that finds a Mac, on iOS: a Mac found, with its kind on a tile, its name, where it is, and Pair,
/// which rests while a Mac connects; or, where the first one will be, a spinner and that Echo looks. The one fades to
/// the other in its place.
struct FindingCard: View {
  enum Face: Identifiable {
    /// No Mac yet.
    case looking(IntroductionLine)
    /// A Mac found, its button titled `pair`, which Return presses where `takesReturn`.
    case mac(NearbyMacState, pair: String, takesReturn: Bool)

    /// The Mac; nil while Echo looks.
    var mac: NearbyMacState? {
      if case .mac(let mac, _, _) = self { mac } else { nil }
    }

    var id: String? {
      mac?.id
    }
  }

  let face: Face
  let press: (NearbyMacState) -> Void

  var body: some View {
    IntroductionList {
      IntroductionRow(
        symbol: face.mac?.symbol ?? Self.noSymbol,
        tile: face.mac == nil ? .busy : .plain,
        title: words.title,
        detail: words.detail,
        dot: face.mac?.dot?.color,
        isDimmed: face.mac?.isDimmed == true
      ) {
        if case .mac(let mac, let pair, let takesReturn) = face {
          Button(pair) { press(mac) }
            .buttonStyle(.capsule(.primary, .small))
            .keyboardShortcut(takesReturn ? .defaultAction : nil)
            .disabled(!mac.canPair)
            .transition(Motion.introductionSwap)
        }
      }
      .accessibilityElement(children: .combine)
    }
  }

  private var words: IntroductionLine {
    switch face {
    case .looking(let words): words
    case .mac(let mac, _, _): IntroductionLine(title: mac.name, detail: mac.detail)
    }
  }

  // The tile has a spinner in its symbol's place then.
  private static let noSymbol = ""
}

#if DEBUG
  #Preview("Looking, a Mac found, one with a long name, and one that connects, light and dark") {
    LightAndDark {
      VStack(spacing: IntroductionLayout.stackedGap) {
        FindingCard(face: .looking(PreviewStates.introductionLookingRow)) { _ in }
        ForEach(PreviewStates.introductionNearby + [PreviewStates.introductionOpening]) { mac in
          FindingCard(face: .mac(mac, pair: PreviewStates.introductionPair, takesReturn: false)) { _ in }
        }
      }
      .frame(width: PreviewStates.phoneWidth)
      .padding()
      .background(Colors.page)
    }
  }
#endif
