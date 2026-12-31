import SwiftUI

/// What the person says on a card of its own (``TalkSaid``), as tall as it takes up to so many lines, whose words a tap
/// has fixed.
struct TalkPassage: View {
  let talk: TalkState
  let font: Font
  /// The most lines.
  let lines: Int
  /// How tall the card's own room over it is, where older words fade out.
  let fade: CGFloat
  let send: (KeyRowEvent) -> Void

  var body: some View {
    (talk.hasWords ? TalkSaid.words(talk) : Text(talk.placeholder))
      .font(font)
      .lineLimit(lines)
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: .infinity, alignment: .leading)
      .hidden()
      .overlay {
        TalkSaid(talk: talk, font: font, fade: fade)
          .modifier(LetterTaps(text: talk.said, tapped: talk.fixes(send)))
      }
  }
}

#if DEBUG
  #Preview("One line, then as many as it may take") {
    VStack(spacing: Spacing.xl) {
      ForEach(PreviewStates.talks, id: \.name) { sample in
        TalkPassage(talk: sample.state, font: Typography.talkWords(.standard), lines: 3, fade: Spacing.l) { _ in }
          .frame(width: PreviewStates.phoneWidth)
      }
    }
    .padding()
  }
#endif
