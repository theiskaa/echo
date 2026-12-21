import SwiftUI

/// What fills the stage when there is no picture: the Mac it is about with what happened on its corner, then the
/// message's words (``MessageWords``). While
/// connecting, Echo's mark swaps its parts instead of a Mac.
struct ViewerMessageView: View {
  let message: ViewerMessage
  /// What it stands on, which the badge's ring is drawn in too.
  let ground: Color
  let send: (ViewerEvent) -> Void

  var body: some View {
    VStack(spacing: 0) {
      figure
      MessageWords(message: message, send: send)
    }
    .multilineTextAlignment(.center)
    .animation(Motion.strong(Motion.crossFade), value: message)
    .frame(maxWidth: ViewerLayout.messageWidth)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(ground)
    .modifier(MessageEscape(escape: message.escape, send: send))
  }

  @ViewBuilder private var figure: some View {
    if let device = message.device {
      DeviceBadge(device: device, badge: message.badge, figure: .message, ground: ground)
        .padding(.bottom, ViewerLayout.deviceGap)
    }
  }
}

#if DEBUG
  @MainActor private func sampleMessage(_ message: ViewerMessage) -> some View {
    ViewerMessageView(message: message, ground: Colors.card) { _ in }
      .frame(width: 520, height: 325)
  }

  #Preview("Ended") {
    sampleMessage(PreviewStates.ended)
  }

  #Preview("Ended, dark") {
    sampleMessage(PreviewStates.ended)
      .preferredColorScheme(.dark)
  }

  #Preview("Not the paired Mac") {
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
