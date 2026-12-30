import SwiftUI

/// What the person says as they talk to type, on one line in the keys row itself, where the row has the width and no
/// pad holds the words, so nothing of the Mac's picture is covered (``TalkStand/holdsWords``): how loud they are at its
/// start, and beside that the words, the newest always in sight as older ones go under the dots, a tap on one having it
/// fixed. VoiceOver leaves it
/// alone while the microphone is open, as it would be heard.
struct TalkLine: View {
  let talk: TalkState
  let send: (KeyRowEvent) -> Void

  var body: some View {
    HStack(spacing: Spacing.m) {
      TalkMeter(axis: .horizontal)
        .frame(width: TalkLayout.lineMeter)
      words
        .font(Typography.talkLine(talk.size))
        .lineLimit(1)
        .truncationMode(.head)
        .frame(maxWidth: .infinity, alignment: .leading)
        .environment(\.layoutDirection, talk.isRightToLeft ? .rightToLeft : .leftToRight)
        .animation(Motion.wordIn, value: talk.said)
        .modifier(LetterTaps(text: talk.said, tapped: talk.fixes(send)))
        .accessibilityHidden(while: talk.hears)
    }
    .padding(.trailing, TalkLayout.meterInset)
  }

  private var words: Text {
    talk.hasWords
      ? talk.words
      : Text(talk.placeholder)
        .foregroundStyle(Colors.secondaryLabel)
  }
}

#if DEBUG
  #Preview("Listening, words, a long text and one from the right, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.talks, id: \.name) { sample in
          TalkLine(talk: sample.state) { _ in }
            .frame(width: TalkLayout.leastLine, height: KeyRowFit.height(key: KeyRowLayout.key))
            .glassCard(radius: KeyRowFit.height(key: KeyRowLayout.key) / 2)
        }
      }
      .environment(PreviewStates.talkBeat)
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
