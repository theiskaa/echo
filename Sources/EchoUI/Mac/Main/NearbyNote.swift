import SwiftUI

/// What the pair page says under its card while no Mac is nearby: one quiet line, with a small spinner while a look is
/// under way and at most one link at its end. Its slot keeps one height, so the card stays where it is.
struct NearbyNote: View {
  let note: NearbyNoteState
  let send: (MainWindowEvent) -> Void

  var body: some View {
    HStack(spacing: Spacing.xs) {
      if note.isLooking {
        ProgressView()
          .controlSize(.small)
          .padding(.trailing, Spacing.xs)
      }
      Text(note.line)
        .foregroundStyle(.secondary)
      if let action = note.action {
        Button(action.title) { send(action.event) }
          .buttonStyle(.plain)
          .foregroundStyle(Color.accentColor)
      }
    }
    .font(Typography.small)
    .multilineTextAlignment(.center)
    .frame(maxWidth: .infinity, minHeight: MainLayout.noteSlot)
    .accessibilityElement(children: .contain)
  }
}

#if DEBUG
  #Preview("None found, looking and no key") {
    VStack(spacing: Spacing.xxl) {
      ForEach(PreviewStates.nearbyNotes, id: \.line) { note in
        NearbyNote(note: note) { _ in }
      }
    }
    .padding(Spacing.xxl)
    .frame(width: MainLayout.pairPageWidth)
    .background(Colors.card)
  }
#endif
