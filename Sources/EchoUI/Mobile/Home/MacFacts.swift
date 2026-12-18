import SwiftUI

/// A paired Mac's facts under Open on its page on iOS, one group of rows in the look of a list's: when it was last
/// opened and its address, each on one line, the address shortened in its middle where it is long, and Pointing's
/// menu. Where text is at an accessibility size a value goes under its label where the two don't fit on a line, and
/// shows whole there: it wraps, the address after one of its dots.
struct MacFacts: View {
  let facts: MacFactsState
  let send: (MobileEvent) -> Void
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    FormGroup(look: .sheet, rowsLead: .nothing) {
      FormRow(title: facts.lastOpened) {
        value(facts.opened)
      }
      FormRow(title: facts.address) {
        value(textSize.isAccessibilitySize ? facts.reachedAt.breakingAtDots : facts.reachedAt)
          .truncationMode(.middle)
      }
      MenuRow(row: facts.pointing) { send(.macPointing(facts.id, $0)) }
        // The page's blue is Open's alone: the choice reads as the values above it do.
        .tint(.secondary)
    }
  }

  private func value(_ words: String) -> some View {
    Text(words)
      .font(Typography.rowValue)
      .foregroundStyle(.secondary)
      .lineLimit(textSize.isAccessibilitySize ? nil : 1)
  }
}

#if DEBUG
  #Preview("A Mac's facts, light and dark") {
    LightAndDark {
      MacFacts(facts: PreviewStates.macFacts(PreviewStates.macLinks.mac)) { _ in }
        .frame(width: MainLayout.pageWidth)
        .padding()
        .background(Palette.listGround)
    }
  }
#endif
