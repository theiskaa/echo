import SwiftUI

/// A Mac's facts under Open on its page on the Mac, one group of rows: when it was last opened, and where it is
/// reached, shortened in its middle where it is long, and selectable, so it can be copied.
struct MacPageFacts: View {
  let facts: MacPageFactsState

  var body: some View {
    FormGroup(look: .card, rowsLead: .nothing) {
      FormRow(title: facts.lastOpened) {
        Text(facts.opened)
          .foregroundStyle(Colors.secondaryLabel)
          .lineLimit(1)
      }
      FormRow(title: facts.address) {
        Text(facts.reachedAt)
          .foregroundStyle(Colors.secondaryLabel)
          .lineLimit(1)
          .truncationMode(.middle)
          .textSelection(.enabled)
      }
    }
    .frame(width: MainLayout.pageFactsWidth)
  }
}

#if DEBUG
  #Preview("A Mac's facts, a short address and a long one, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.m) {
        ForEach(PreviewStates.macPageFacts, id: \.reachedAt) { facts in
          MacPageFacts(facts: facts)
        }
      }
      .padding()
      .background(Colors.card)
    }
  }
#endif
