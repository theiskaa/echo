import SwiftUI

/// A visit's note on a solid card: what happened, why under it, and a quiet button across it for what to do instead,
/// with a ✕ where the person can put it away. Where it holds nothing to press it takes no touch: what is under it does.
struct NoteCard: View {
  let note: NoteCardState
  /// The most it spreads.
  var width = NoteCardLayout.width
  /// Whether its button can do what it says now; dimmed and still otherwise.
  var canAct = true
  var act: () -> Void = {}
  var close: () -> Void = {}

  var body: some View {
    VStack(alignment: .leading, spacing: NoteCardLayout.gap) {
      HStack(alignment: .top, spacing: Spacing.s) {
        words
          .frame(maxWidth: .infinity, alignment: .leading)
        if let name = note.close {
          Button(action: close) {
            Image(systemName: "xmark")
              .font(Typography.small.weight(.semibold))
              .foregroundStyle(Colors.secondaryLabel)
          }
          .buttonStyle(.circle(.quiet, .small))
          .named(name)
        }
      }
      if let action = note.action {
        Button(action, action: act)
          .buttonStyle(.capsule(.quiet, .large, fills: true))
          .disabled(!canAct)
      }
    }
    .padding(NoteCardLayout.padding)
    .frame(maxWidth: width)
    .modifier(CornerCardGround(face: .solid))
    // As tall as its words, wherever it stands: over the keys row it stands on nothing as tall.
    .fixedSize(horizontal: false, vertical: true)
    .dynamicTypeSize(...NoteCardLayout.largestText)
    .allowsHitTesting(note.action != nil || note.close != nil)
  }

  private var words: some View {
    VStack(alignment: .leading, spacing: Spacing.xxs) {
      if let title = note.title {
        EvenWords(title)
          .font(Typography.calloutTitle)
      }
      EvenWords(note.words)
        .font(Typography.small)
        .foregroundStyle(note.title == nil ? Colors.label : Colors.secondaryLabel)
    }
    .accessibilityElement(children: .combine)
  }
}

#if DEBUG
  #Preview("A paste that sent nothing, the paste tip, and words alone; light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.noteCards, id: \.words) { note in
          NoteCard(note: note)
        }
      }
      .frame(width: PreviewStates.phoneWidth)
      .padding()
      .background(Colors.page)
    }
  }
#endif
