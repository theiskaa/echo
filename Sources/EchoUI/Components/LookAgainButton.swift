import SwiftUI

/// Look Again on a page, in the accent where it is the page's one thing to do, with a spinner in its symbol's place
/// while a look is under way.
struct LookAgainButton: View {
  let look: LookAgainState
  let press: () -> Void

  var body: some View {
    Button(action: press) {
      HStack(spacing: Spacing.xs) {
        if look.isLooking {
          ProgressView()
            .controlSize(.mini)
        } else {
          Image(systemName: "arrow.clockwise")
            .accessibilityHidden(true)
        }
        Text(look.title)
      }
    }
    .buttonStyle(.capsule(look.isMain ? .primary : .secondary, .page))
    .disabled(look.isLooking)
  }
}

#if DEBUG
  #Preview("At rest, as the one thing to do, and looking, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.m) {
        LookAgainButton(look: PreviewStates.lookAgain) {}
        LookAgainButton(look: PreviewStates.lookAgainMain) {}
        LookAgainButton(look: PreviewStates.lookingAgain) {}
      }
      .padding()
      .background(Colors.card)
    }
  }
#endif
