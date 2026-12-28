import SwiftUI

/// What a paired Mac's page on iOS shows in its button's place while the Mac may not be the one paired: what happened,
/// why it may be, and Pair Again…, quiet and never blue, as going on isn't the thing to do but a choice.
struct OtherKeyCard: View {
  let note: OtherKeyNoteState
  let pairAgain: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.xs) {
      Text(note.title)
        .font(Typography.headline)
        .accessibilityAddTraits(.isHeader)
      Text(note.detail)
        .font(Typography.small)
        .foregroundStyle(Colors.secondaryLabel)
      Button(note.pairAgain, action: pairAgain)
        .buttonStyle(.capsule(.quiet, .large, fills: true))
        .padding(.top, Spacing.s)
    }
    .fixedSize(horizontal: false, vertical: true)
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(Spacing.l)
    .background(Colors.listCard, in: RoundedRectangle(cornerRadius: Radius.group))
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      OtherKeyCard(note: PreviewStates.otherKeyNote) {}
        .padding()
        .frame(width: PreviewStates.phoneWidth)
        .background(Colors.listGround)
    }
  }
#endif
