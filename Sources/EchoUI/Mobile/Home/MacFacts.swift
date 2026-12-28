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
        value(facts.reachedAt.breakingAtDots, lines: 2)
          .truncationMode(.middle)
      }
      .endingWide()
      MenuRow(row: facts.pointing) { send(.macPointing(facts.id, $0)) }
    }
  }

  private func value(_ words: String, lines: Int = 1) -> some View {
    Text(words)
      .font(Typography.rowValue)
      .foregroundStyle(Colors.secondaryLabel)
      .lineLimit(textSize.isAccessibilitySize ? nil : lines)
  }
}

#if DEBUG
  #Preview("A Mac's facts, light and dark") {
    LightAndDark {
      MacFacts(facts: PreviewStates.macFacts("Office", at: "office.example.ts.net")) { _ in }
        .frame(width: MainLayout.pageWidth)
        .padding()
        .background(Colors.listGround)
    }
  }
#endif
