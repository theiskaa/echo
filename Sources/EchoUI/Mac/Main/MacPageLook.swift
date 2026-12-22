import SwiftUI

/// Look Again in Open's place on the page of a Mac that can't be opened now, with a spinner while a look is under way.
struct MacPageLook: View {
  let look: MacPageLookState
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
    .buttonStyle(.capsule(.secondary, .page))
    .disabled(look.isLooking)
  }
}

#if DEBUG
  #Preview("At rest and looking, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.m) {
        MacPageLook(look: PreviewStates.lookAgain) {}
        MacPageLook(look: PreviewStates.lookingAgain) {}
      }
      .padding()
      .background(Colors.card)
    }
  }
#endif
