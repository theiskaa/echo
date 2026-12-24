import SwiftUI

/// A card of the page that finds a Mac, on iOS: a Mac found, with its kind on a tile, its name, where it is, and Pair,
/// which rests while a Mac connects; or, where the first one will be, a spinner and that Echo looks. The one fades to
/// the other in its place.
struct FindingCard: View {
  let row: FindingRow
  let press: (NearbyMacState) -> Void

  var body: some View {
    IntroductionList {
      IntroductionRow(
        symbol: row.symbol,
        tile: row.tile,
        title: row.title,
        detail: row.detail,
        dot: row.dot?.color,
        isDimmed: row.isDimmed
      ) {
        if let pair = row.pair {
          Button(pair.title) { press(pair.mac) }
            .buttonStyle(.capsule(.primary, .small))
            .keyboardShortcut(pair.takesReturn ? .defaultAction : nil)
            .disabled(!pair.mac.canPair)
            .transition(Motion.introductionSwap)
        }
      }
      .accessibilityElement(children: .combine)
    }
  }
}

#if DEBUG
  #Preview("Looking, a Mac found, one with a long name, and one that connects, light and dark") {
    LightAndDark {
      VStack(spacing: IntroductionLayout.stackedGap) {
        ForEach(PreviewStates.introductionFindings, id: \.name) { sample in
          ForEach(sample.state.body.cards(in: FindingPlace())) { row in
            FindingCard(row: row) { _ in }
          }
        }
      }
      .frame(width: PreviewStates.phoneWidth)
      .padding()
      .background(Colors.page)
    }
  }
#endif
