import SwiftUI

/// A visit message's words, the same in the Mac's window and on a page on iOS: the title, the line under it, then what
/// the message has under them (``MessageTail``), a code, a quiet wait or the buttons that lead on, and sometimes a help
/// line. The title and its line cross-fade as they change.
struct MessageWords: View {
  let message: ViewerMessage
  /// Whether VoiceOver hears the title as a heading, as on iOS, where the message is a page of its own.
  var heading = false
  /// Where the lines stand: in the middle, or at the leading edge where the words stand beside what is under them.
  var alignment = HorizontalAlignment.center
  /// Whether what stands under the words is drawn here, or beside them, by whoever placed them.
  var tail = true
  /// Whether the buttons stand under the words, or at the page's foot, by whoever placed them.
  var actions = true
  /// Whether the title asks about the code, as on a page as wide as an iPad's: the code stands right under it, large,
  /// its two answers under that, and the line on what comes after them last.
  var asks = false
  let send: (ViewerEvent) -> Void

  var body: some View {
    VStack(alignment: alignment, spacing: 0) {
      Text(message.title)
        .font(Typography.stateTitle)
        .contentTransition(.opacity)
        .accessibilityAddTraits(heading ? .isHeader : [])
      if !asks {
        line
          .padding(.top, ViewerLayout.bodyGap)
      }
      if tail {
        MessageTail(message: message, actions: actions, asks: asks, send: send)
      }
      if asks {
        line
          .padding(.top, ViewerLayout.helpGap)
      }
    }
  }

  private var line: some View {
    Text(message.body)
      .font(Typography.body)
      .lineSpacing(Typography.bodyLeading)
      .foregroundStyle(.secondary)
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
