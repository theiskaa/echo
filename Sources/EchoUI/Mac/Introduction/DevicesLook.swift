import SwiftUI

/// What stands beside the heading of the Macs on the introduction's last page: that Echo looks for them, or Look Again
/// once a look ended. One fades to the other in one place.
struct DevicesLook: View {
  let look: LookAgainState
  let press: () -> Void

  var body: some View {
    ZStack(alignment: .trailing) {
      if look.isLooking {
        HStack(spacing: IntroductionLayout.doneGap) {
          ProgressView()
            .controlSize(.mini)
            .accessibilityHidden(true)
          Text(look.title)
        }
        .foregroundStyle(Colors.secondaryLabel)
        .transition(Motion.introductionSwap)
      } else {
        Button(look.title, action: press)
          .buttonStyle(IntroductionLinkStyle())
          .transition(Motion.introductionSwap)
      }
    }
    .font(Typography.small)
    .animation(Motion.introductionFade, value: look)
  }
}

#if DEBUG
  #Preview("Looking, and ended, light and dark") {
    LightAndDark {
      VStack(alignment: .trailing, spacing: Spacing.l) {
        DevicesLook(look: PreviewStates.lookingAgain) {}
        DevicesLook(look: PreviewStates.lookAgain) {}
      }
      .padding()
      .background(Colors.page)
    }
  }
#endif
