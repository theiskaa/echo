import SwiftUI

/// What the person says as they talk to type, large and from the top, so each word stays where it came as the next ones
/// fade in after it: the words that stay as they are in the label's ink, the ones that may still change in the second;
/// before the first, that Echo listens. The newest are always in sight, and older ones that no longer fit fade out at
/// the top. At the foot, once there are any, is how to send them, which never gives way to them and has its room kept
/// until then, so nothing moves as the first word comes. It stands on the pad's own face or, where no pad has the room,
/// on a glass card, which covers no more than its words need and grows upward line by line. A tap on a word has it
/// fixed: on the card it is taken here, and on the pad, whose fingers go on moving the pointer over the words, by the
/// pad (``TalkTouch``). VoiceOver leaves it alone while the microphone is open, as it would be heard.
struct TalkTranscript: View {
  /// Where it stands.
  enum Look: Equatable {
    /// Straight on the pad.
    case pad
    /// On a glass card of its own, as tall as its words, up to so many lines.
    case card(lines: Int)
  }

  let talk: TalkState
  let look: Look
  var send: (KeyRowEvent) -> Void = { _ in }

  var body: some View {
    switch look {
    case .pad:
      content {
        TalkSaid(talk: talk, font: Typography.talkWords(talk.size), fade: TalkLayout.padding)
          .modifier(TalkTouched(talk: talk))
      }
      .allowsHitTesting(false)
    case .card(let lines):
      content {
        TalkPassage(
          talk: talk,
          font: Typography.talkWords(talk.size),
          lines: lines,
          fade: TalkLayout.padding,
          send: send
        )
      }
      .fixedSize(horizontal: false, vertical: true)
      .background(
        Colors.page.opacity(TalkLayout.cardGround),
        in: RoundedRectangle(cornerRadius: TalkLayout.cardCorner)
      )
      .glassCardApart(radius: TalkLayout.cardCorner)
      // Round the glass too, which grows with the line that comes.
      .animation(Motion.wordIn, value: talk.said)
      .animation(Motion.promptChange, value: talk.placeholder)
    }
  }

  // The words, then how to send them.
  private func content(@ViewBuilder _ words: () -> some View) -> some View {
    VStack(spacing: TalkLayout.gap) {
      words()
      Text(talk.hint)
        .font(Typography.small)
        .foregroundStyle(Colors.label)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .opacity(talk.hasWords ? 1 : 0)
        .animation(Motion.wordIn, value: talk.hasWords)
        .accessibilityHidden(while: !talk.hasWords)
    }
    .frame(maxWidth: TalkLayout.column)
    .padding(TalkLayout.padding)
    .frame(maxWidth: .infinity)
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .accessibilityElement(children: .combine)
    .accessibilityHidden(while: talk.hears)
  }
}

#if DEBUG
  #Preview("On a phone's pad: getting ready, listening, words and a long text; light and dark") {
    talks(.pad)
  }

  #Preview("On a card: getting ready, listening, words and a long text; light and dark") {
    talks(.card(lines: TalkLayout.cardLines))
  }

  @MainActor private func talks(_ look: TalkTranscript.Look) -> some View {
    let tall = TalkLayout.height(lines: TalkLayout.cardLines, at: .large)
    return LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.talks, id: \.name) { sample in
          TalkTranscript(talk: sample.state, look: look)
            .frame(width: PreviewStates.phoneWidth, height: tall, alignment: .bottom)
        }
      }
      .sampleOver(look == .pad ? AnyShapeStyle(Colors.padSlab) : AnyShapeStyle(PreviewStates.wallpaper))
    }
  }
#endif
