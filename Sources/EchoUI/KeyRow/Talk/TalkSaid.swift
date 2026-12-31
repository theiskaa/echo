import SwiftUI

/// What the person says as they talk to type, in the room it is given, from the top, so each word stays where it came
/// as the next ones fade in after it: the newest always in sight, and older ones that no longer fit fading out in the
/// room over it. Before the first word, that Echo listens (``TalkPrompt``).
struct TalkSaid: View {
  let talk: TalkState
  let font: Font
  /// How tall the room over it is, where older words fade out.
  let fade: CGFloat

  var body: some View {
    GeometryReader { room in
      ZStack(alignment: .topLeading) {
        TalkPrompt(talk: talk)
        Self.words(talk)
          .textRenderer(TalkWordsArrive(talk.said))
          .animation(Motion.wordIn, value: talk.said)
          .frame(maxWidth: .infinity, alignment: .leading)
          .environment(\.layoutDirection, talk.isRightToLeft ? .rightToLeft : .leftToRight)
      }
      .font(font)
      .frame(maxWidth: .infinity, minHeight: room.size.height, alignment: .topLeading)
      .fixedSize(horizontal: false, vertical: true)
      .frame(height: room.size.height, alignment: .bottom)
    }
    .mask { mask }
  }

  /// The words, with what keeps the last of them on its line.
  ///
  /// - Parameter talk: The talk.
  /// - Returns: The text.
  static func words(_ talk: TalkState) -> Text {
    Text("\(talk.words)\(TalkLayout.wordsEnd)")
  }

  // Words that fit show whole.
  private var mask: some View {
    VStack(spacing: .zero) {
      LinearGradient(gradient: TalkLayout.fade, startPoint: .top, endPoint: .bottom)
        .frame(height: fade)
      Color.black
    }
    .padding(.top, -fade)
  }
}

#if DEBUG
  #Preview("Two lines: listening, words and a long text; light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.xl) {
        ForEach(PreviewStates.talks, id: \.name) { sample in
          TalkPassage(talk: sample.state, font: Typography.talkLine(.standard), lines: 2, fade: Spacing.l) { _ in }
            .frame(width: PreviewStates.phoneWidth)
        }
      }
      .padding()
      .background(Colors.page)
    }
  }
#endif
