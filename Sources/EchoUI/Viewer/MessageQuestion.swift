import SwiftUI

/// The question whether the other Mac shows this code, as the Mac's window asks it: the code right under it, what comes
/// after a yes, then the two answers, each as wide as the other.
struct MessageQuestion: View {
  let message: ViewerMessage
  let code: String
  let send: (ViewerEvent) -> Void

  var body: some View {
    VStack(spacing: ViewerLayout.questionGap) {
      BalancedLines {
        Text(message.title)
          .font(Typography.stateTitle)
          .accessibilityAddTraits(.isHeader)
      }
      MessageCode(code: code)
      BalancedLines {
        Text(message.body)
          .font(Typography.body)
          .lineSpacing(Typography.bodyLeading)
          .foregroundStyle(.secondary)
      }
      MessageActions(message: message, shares: true, send: send)
        .fixedSize()
    }
    .multilineTextAlignment(.center)
    .frame(maxWidth: ViewerLayout.messageWidth)
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      MessageQuestion(message: PreviewStates.compare, code: PreviewStates.compare.code ?? "") { _ in }
        .sampleOver(Colors.card)
    }
  }
#endif
