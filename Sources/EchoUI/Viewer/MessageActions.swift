import SwiftUI

/// A viewer message's buttons. Under its words they stand side by side, the safe one first, or, where they don't fit so
/// and text grows, one over the other. At a page's foot on iOS each is as wide as the foot, the one that goes on over
/// the other.
struct MessageActions: View {
  let message: ViewerMessage
  /// Whether they stand at a page's foot, not under the words.
  var atFoot = false
  let send: (ViewerEvent) -> Void

  var body: some View {
    if atFoot {
      column(.page)
    } else if ControlLayout.growsWithText {
      ViewThatFits(in: .horizontal) {
        line
        column(.large)
      }
    } else {
      line
    }
  }

  private var line: some View {
    HStack(spacing: ViewerLayout.actionGap) {
      if let secondary = message.secondary {
        button(secondary)
      }
      if let action = message.action {
        button(action)
      }
    }
  }

  private func column(_ size: CapsuleButtonStyle.Size) -> some View {
    VStack(spacing: ViewerLayout.actionGap) {
      if let action = message.action {
        button(action, size, fills: true)
      }
      if let secondary = message.secondary {
        button(secondary, size, fills: true)
      }
    }
  }

  private func button(
    _ action: ViewerAction,
    _ size: CapsuleButtonStyle.Size = .large,
    fills: Bool = false
  ) -> some View {
    // The whole capsule takes the click and darkens while pressed.
    Button(action.title) { send(action.event) }
      .buttonStyle(.capsule(action.isDefault ? .primary : .secondary, size, fills: fills))
      .keyboardShortcut(action.isDefault ? .defaultAction : nil)
  }
}

#if DEBUG
  #Preview("Under the words and at a page's foot, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.xl) {
        MessageActions(message: PreviewStates.compare) { _ in }
        MessageActions(message: PreviewStates.compare, atFoot: true) { _ in }
      }
      .frame(width: ViewerLayout.messageWidth)
      .sampleOver(Colors.card)
    }
  }
#endif
