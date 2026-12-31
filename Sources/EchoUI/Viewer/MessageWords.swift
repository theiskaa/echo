import SwiftUI

/// A visit message's words, the same in the Mac's window and on a page on iOS: the title, a heading to VoiceOver, the
/// line under it, then what the message has under them (``MessageTail``), a code, a quiet line or the buttons that lead
/// on, and sometimes a help line. Where text is at an accessibility size a code comes before the line. The title and
/// its line cross-fade as they change.
struct MessageWords: View {
  let message: ViewerMessage
  /// Where the lines stand: in the middle, or at the leading edge where the words stand beside what is under them.
  var alignment = HorizontalAlignment.center
  /// Whether what stands under the words is drawn here, or beside them, by whoever placed them.
  var tail = true
  /// Whether the buttons stand under the words, or at the page's foot, by whoever placed them.
  var actions = true
  /// Whether the code is large, its two answers as wide as it under it, as on a page as wide as an iPad's.
  var asks = false
  let send: (ViewerEvent) -> Void
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    VStack(alignment: alignment, spacing: 0) {
      WholeWords(words: message.title, isEven: true)
        .font(Typography.stateTitle)
        .contentTransition(.opacity)
        .accessibilityAddTraits(.isHeader)
        .dynamicTypeSize(...(codeFirst ? ViewerLayout.questionText : .accessibility5))
      if !codeFirst {
        line
          .padding(.top, ViewerLayout.bodyGap)
      }
      if tail {
        MessageTail(message: message, actions: actions, asks: asks, send: send)
      }
      if codeFirst {
        line
          .padding(.top, ViewerLayout.helpGap)
      }
    }
  }

  // Whether the code stands right under the question, and the line on what comes after its answers last: at an
  // accessibility size, where the line alone fills a phone's screen.
  private var codeFirst: Bool {
    tail && message.code != nil && textSize.isAccessibilitySize
  }

  private var line: some View {
    EvenWords(message.body)
      .font(Typography.body)
      .lineSpacing(Typography.bodyLeading)
      .foregroundStyle(Colors.secondaryLabel)
      .contentTransition(.opacity)
  }
}

#if DEBUG
  #Preview("Ended, comparing the code and waiting, light and dark") {
    LightAndDark {
      HStack(alignment: .top, spacing: Spacing.xl) {
        ForEach([PreviewStates.ended, PreviewStates.compare, PreviewStates.matched], id: \.title) { message in
          MessageWords(message: message) { _ in }
            .frame(width: ViewerLayout.messageWidth)
        }
      }
      .multilineTextAlignment(.center)
      .sampleOver(Colors.card)
    }
  }

  #Preview("Asking about the code, light and dark") {
    LightAndDark {
      MessageWords(message: PreviewStates.compare, asks: true) { _ in }
        .frame(width: ViewerLayout.messageWidth)
        .multilineTextAlignment(.center)
        .sampleOver(Colors.card)
    }
  }
#endif
