import SwiftUI

/// What fills the stage when there is no picture: Echo's mark with its rings while connecting, or the Mac it is about
/// with what happened on its corner, over the message's words (``MessageWords``). The words begin at one height
/// whatever they say (``NoteStand``), so nothing over them moves as connecting gives way to a wait or to how it ended;
/// with more to say than the room holds, as about a Mac with a long name in the smallest window, it scrolls. A code to
/// compare is a question in the middle, with no figure over it (``MessageQuestion``).
struct ViewerMessageView: View {
  let message: ViewerMessage
  /// What it stands on, which the badge's ring is drawn in too.
  let ground: Color
  let send: (ViewerEvent) -> Void

  var body: some View {
    GeometryReader { room in
      if let code = message.code {
        MessageQuestion(message: message, code: code, send: send)
          .frame(maxWidth: .infinity, maxHeight: .infinity)
      } else {
        note(in: room.size.height)
      }
    }
    .animation(Motion.strong(Motion.crossFade), value: message)
    .background(ground)
    .modifier(MessageEscape(escape: message.escape, send: send))
  }

  private func note(in room: CGFloat) -> some View {
    ScrollView {
      NoteLayout(room: room) {
        NoteFigure(note: message, badge: message.badge, figure: .message, ground: ground)
          .frame(width: ViewerLayout.noteFigure, height: ViewerLayout.noteFigure)
          .padding(.bottom, MainLayout.connectingGap)
        // The words come in as one: each line on its own slid the title over the line under it on iOS.
        MessageWords(message: message, send: send)
          .frame(maxWidth: ViewerLayout.messageWidth)
          .padding(.bottom, ViewerLayout.noteEdge)
          .geometryGroup()
      }
      .multilineTextAlignment(.center)
    }
    .scrollBounceBehavior(.basedOnSize)
  }
}

#if DEBUG
  @MainActor private func sampleMessage(_ message: ViewerMessage) -> some View {
    ViewerMessageView(message: message, ground: Colors.card) { _ in }
      .frame(width: 520, height: 325)
  }

  #Preview("Connecting") {
    sampleMessage(PreviewStates.connecting)
  }

  #Preview("Connecting, dark") {
    sampleMessage(PreviewStates.connecting)
      .preferredColorScheme(.dark)
  }

  #Preview("Ended") {
    sampleMessage(PreviewStates.ended)
  }

  #Preview("Ended, dark") {
    sampleMessage(PreviewStates.ended)
      .preferredColorScheme(.dark)
  }

  #Preview("Not the paired device") {
    sampleMessage(PreviewStates.otherKey)
  }

  #Preview("Pairing lost") {
    sampleMessage(PreviewStates.lostPairing)
  }

  #Preview("Compare the code") {
    sampleMessage(PreviewStates.compare)
  }

  #Preview("Waiting for Allow") {
    sampleMessage(PreviewStates.matched)
  }

  #Preview("Screen Recording off there") {
    sampleMessage(PreviewStates.screenRecordingOff)
  }

  #Preview("Echo reopening there") {
    sampleMessage(PreviewStates.reopening)
  }

  #Preview("Codes didn't match, dark") {
    sampleMessage(PreviewStates.codesDiffer)
      .preferredColorScheme(.dark)
  }

  @MainActor private func allMessages() -> some View {
    ScrollView {
      VStack(spacing: 0) {
        ForEach(PreviewStates.everyState, id: \.title) { message in
          sampleMessage(message)
          Divider()
        }
      }
    }
    .frame(height: 650)
  }

  #Preview("Every state") {
    allMessages()
  }

  #Preview("Every state, dark") {
    allMessages()
      .preferredColorScheme(.dark)
  }
#endif
