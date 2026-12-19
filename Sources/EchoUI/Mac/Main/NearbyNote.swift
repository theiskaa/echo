import SwiftUI

/// What the pair page says while no Mac is nearby: what to do on the other Mac, with Open Setup and Look Again.
struct NearbyNote: View {
  let note: NearbyNoteState
  let send: (MainWindowEvent) -> Void

  var body: some View {
    VStack(spacing: Spacing.s) {
      Text(note.title)
        .font(Typography.headline)
        .accessibilityAddTraits(.isHeader)
      Text(note.detail)
        .font(Typography.small)
        .foregroundStyle(.secondary)
        .lineSpacing(Typography.captionLeading)
        .fixedSize(horizontal: false, vertical: true)
      HStack(spacing: ViewerLayout.actionGap) {
        Button(note.openSetup) { send(.panel(.openSetup)) }
        if let lookAgain = note.lookAgain {
          Button(lookAgain) { send(.main(.lookAgain)) }
        }
      }
      .buttonStyle(.capsule(.secondary, .small))
      .padding(.top, Spacing.s)
    }
    .multilineTextAlignment(.center)
    .frame(maxWidth: .infinity)
  }
}

#if DEBUG
  #Preview("None found, searching, and no key") {
    VStack(spacing: Spacing.xxl) {
      ForEach(PreviewStates.nearbyNotes, id: \.title) { note in
        NearbyNote(note: note) { _ in }
      }
    }
    .padding(Spacing.xxl)
    .frame(width: MainLayout.pageWidth)
    .background(Colors.card)
  }
#endif
