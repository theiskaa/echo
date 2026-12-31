import SwiftUI

/// What stands in the words' place until the first is heard: that Echo is getting ready, then that it listens. The one
/// melts into the other where it stands, and the last is gone almost at once as the first word comes, which fades in
/// at the same place. With Reduce Motion they only fade.
struct TalkPrompt: View {
  let talk: TalkState
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ZStack(alignment: .topLeading) {
      if !talk.hasWords {
        Text(talk.placeholder)
          .foregroundStyle(Colors.secondaryLabel)
          .id(talk.placeholder)
          .transition(reduceMotion ? AnyTransition(.opacity) : AnyTransition(.blurReplace))
      }
    }
    .animation(Motion.promptChange, value: talk.placeholder)
    .animation(Motion.promptOut, value: talk.hasWords)
  }
}

#if DEBUG
  #Preview("Tap it: getting ready, listening, then the first word") {
    @Previewable @State var turn = 0
    let turns = [PreviewStates.talkReady, PreviewStates.talkListening, PreviewStates.talkWords]
    TalkPrompt(talk: turns[turn % turns.count])
      .font(Typography.talkWords(.standard))
      .frame(width: PreviewStates.phoneWidth, alignment: .topLeading)
      .contentShape(Rectangle())
      .onTapGesture { turn += 1 }
  }
#endif
