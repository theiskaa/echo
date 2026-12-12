import SwiftUI

/// A paired Mac's facts under Open on its page on iOS, one group of rows in the look of a list's: when it was last
/// opened and its address, each on one line, smaller where it doesn't fit and the address then shortened in its
/// middle, and Pointing's menu. Where text is at an accessibility size a value goes under its label where the two
/// don't fit on a line.
struct MacFacts: View {
  let facts: MacFactsState
  let send: (MobileEvent) -> Void

  var body: some View {
    FormGroup(look: .sheet, rowsLead: .nothing) {
      FormRow(title: facts.lastOpened) {
        value(facts.opened)
      }
      FormRow(title: facts.address) {
        value(facts.reachedAt)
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
      .lineLimit(1)
      .minimumScaleFactor(Typography.oneLineLeastScale)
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
