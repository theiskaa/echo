import SwiftUI

/// The middle of an introduction page while a Mac is paired, the same on every device; the page has the message's
/// title, words and buttons. A code stands alone in the room. While the mark waits over the middle (it is the page's
/// to draw), what is done so far or what helps stands under it, clear of the rings. Else it is how it ended: the Mac
/// with what happened on its corner, then the help, then what to do on that Mac, in steps. As one gives way to
/// another, what comes rises into its place and what goes only fades.
struct IntroductionPairing: View {
  let message: ViewerMessage
  /// The room the page has for it.
  let middle: IntroductionMiddle
  let send: (MainEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ZStack(alignment: .top) {
      if message.code != nil {
        tail
          .frame(maxHeight: .infinity, alignment: IntroductionLayout.codePlace)
          .transition(rise)
      } else if middle.isUnderMark {
        VStack(spacing: IntroductionLayout.tailGap) {
          if hasTail {
            tail
              .padding(IntroductionLayout.tailInset)
              // The rings pass behind the words.
              .background(Colors.page, in: RoundedRectangle(cornerRadius: Radius.group))
              .padding(.top, -IntroductionLayout.tailInset.top)
          }
          steps
        }
        .transition(rise)
      } else {
        VStack(spacing: IntroductionLayout.tailGap) {
          if middle.showsPicture, message.device != nil {
            NoteFigure(note: message, badge: message.badge, figure: IntroductionLayout.figure, ground: Colors.page)
          }
          if hasTail {
            tail
          }
          steps
        }
        .transition(rise)
      }
    }
    .animation(reduceMotion ? Motion.reduced : Motion.introductionMove, value: message)
  }

  // What stands under the message's words, without the space it leaves over its first piece, which is the page's here.
  private var tail: some View {
    MessageTail(message: message, actions: false, asks: IntroductionLayout.asksLarge) {
      send(.viewer($0))
    }
    .multilineTextAlignment(.center)
    .padding(.top, -IntroductionLayout.tailLead(message))
  }

  @ViewBuilder private var steps: some View {
    if !message.steps.isEmpty {
      MacSteps(steps: message.steps, ground: Colors.introductionCard)
        .frame(maxWidth: IntroductionLayout.narrowColumn)
    }
  }

  private var hasTail: Bool {
    message.done != nil || message.waiting != nil || message.help != nil
  }

  private var rise: some Transition {
    Motion.introductionRise(still: reduceMotion)
  }
}

#if DEBUG
  #Preview("A code, waiting for Allow, a refusal and steps, light and dark") {
    LightAndDark {
      HStack(alignment: .top, spacing: 0) {
        ForEach(PreviewStates.introductionMessages, id: \.title) { message in
          IntroductionPairing(message: message, middle: PreviewStates.introductionMiddle(for: message)) { _ in }
            .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth)
        }
      }
      .background(Colors.page)
    }
  }
#endif
