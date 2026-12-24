import SwiftUI

/// The middle of an introduction page while a Mac is paired, the same on every device; the page has the message's
/// title, words and buttons. A code stands alone in the room. While a Mac is asked it is what is done so far, or what
/// helps. Else it is how it ended: the Mac with what happened on its corner, then the help, then what to do on that
/// Mac, in steps. As one gives way to another, what comes rises into its place and what goes only fades.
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
      } else {
        VStack(spacing: IntroductionLayout.tailGap) {
          if middle.showsPicture, hasEnded, message.device != nil {
            NoteFigure(note: message, badge: message.badge, figure: IntroductionLayout.figure, ground: Colors.page)
          }
          if hasTail {
            tail
          }
          steps
        }
        // Beside the page's words, which stand in the middle of the height, so does this.
        .frame(maxHeight: middle.isBeside ? .infinity : nil)
        // Each message has its own, so nothing the last one said stays under what this one says.
        .id(message.title)
        .transition(rise)
      }
    }
    .animation(Motion.introductionMove(still: reduceMotion), value: message)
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
      IntroductionList {
        ForEach(Array(message.steps.enumerated()), id: \.offset) { place, step in
          MacStep(number: place + 1, text: step)
        }
      }
      .multilineTextAlignment(.leading)
      .environment(\.formLook, .page)
      .frame(maxWidth: IntroductionLayout.narrowColumn)
    }
  }

  private var hasTail: Bool {
    message.done != nil || message.waiting != nil || message.help != nil
  }

  // A Mac being asked says neither what happened nor what to press.
  private var hasEnded: Bool {
    !message.isBusy && (message.badge != nil || message.action != nil)
  }

  private var rise: some Transition {
    Motion.introductionRise(still: reduceMotion, after: Motion.introductionTurn)
  }
}

#if DEBUG
  #Preview("A code, waiting for Allow, a refusal and steps, light and dark") {
    LightAndDark {
      HStack(alignment: .top, spacing: 0) {
        ForEach(PreviewStates.introductionMessages, id: \.title) { message in
          IntroductionPairing(message: message, middle: PreviewStates.introductionPhone) { _ in }
            .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth)
        }
      }
      .background(Colors.page)
    }
  }
#endif
