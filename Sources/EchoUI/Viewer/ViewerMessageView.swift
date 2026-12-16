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
  #Preview("Ended") {
    ViewerMessageView(message: PreviewStates.ended, ground: Palette.card) { _ in }
      .frame(width: 520, height: 325)
  }

  #Preview("Ended, dark") {
    ViewerMessageView(message: PreviewStates.ended, ground: Palette.card) { _ in }
      .frame(width: 520, height: 325)
      .preferredColorScheme(.dark)
  }

  #Preview("Not the paired Mac") {
    ViewerMessageView(message: PreviewStates.otherKey, ground: Palette.card) { _ in }
      .frame(width: 520, height: 325)
  }

  #Preview("Pairing lost") {
    ViewerMessageView(message: PreviewStates.lostPairing, ground: Palette.card) { _ in }
      .frame(width: 520, height: 325)
  }

  #Preview("Compare the code") {
    ViewerMessageView(message: PreviewStates.compare, ground: Palette.card) { _ in }
      .frame(width: 520, height: 325)
  }

  #Preview("Waiting for Allow") {
    ViewerMessageView(message: PreviewStates.matched, ground: Palette.card) { _ in }
      .frame(width: 520, height: 325)
  }

  #Preview("Screen Recording off there") {
    ViewerMessageView(message: PreviewStates.screenRecordingOff, ground: Palette.card) { _ in }
      .frame(width: 520, height: 325)
  }

  #Preview("Echo reopening there") {
    ViewerMessageView(message: PreviewStates.reopening, ground: Palette.card) { _ in }
      .frame(width: 520, height: 325)
  }

  #Preview("Codes didn't match, dark") {
    ViewerMessageView(message: PreviewStates.codesDiffer, ground: Palette.card) { _ in }
      .frame(width: 520, height: 325)
      .preferredColorScheme(.dark)
  }

  #Preview("Every state") {
    ScrollView {
      VStack(spacing: 0) {
        ForEach(PreviewStates.everyState, id: \.title) { message in
          ViewerMessageView(message: message, ground: Palette.card) { _ in }
            .frame(width: 520, height: 325)
          Divider()
        }
      }
    }
    .frame(height: 650)
  }

  #Preview("Every state, dark") {
    ScrollView {
      VStack(spacing: 0) {
        ForEach(PreviewStates.everyState, id: \.title) { message in
          ViewerMessageView(message: message, ground: Palette.card) { _ in }
            .frame(width: 520, height: 325)
          Divider()
        }
      }
    }
    .frame(height: 650)
    .preferredColorScheme(.dark)
  }
#endif
