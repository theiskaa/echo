import SwiftUI

/// What stands at the end of a permission's row in the introduction: that it is on, a spinner while Echo waits for
/// macOS, that it is next, or nothing. One fades to the other in one place.
struct PermissionEnd: View {
  let standing: MacPermissionState.Standing

  var body: some View {
    ZStack(alignment: .trailing) {
      switch standing {
      case .on(let allowed):
        DoneWord(text: allowed)
          .transition(Motion.introductionSwap)
      case .asked:
        // The row's detail says what it waits for.
        ProgressView()
          .controlSize(.small)
          .accessibilityHidden(true)
          .transition(Motion.introductionSwap)
      case .next(let next):
        Text(next)
          .font(Typography.headline)
          .foregroundStyle(Colors.secondaryLabel)
          .transition(Motion.introductionSwap)
      case .present, .passed:
        EmptyView()
      }
    }
    .frame(minWidth: IntroductionLayout.standing, alignment: .trailing)
    .animation(Motion.introductionFade, value: standing)
  }
}

#if DEBUG
  #Preview("In every state, light and dark") {
    LightAndDark {
      VStack(alignment: .trailing, spacing: Spacing.l) {
        ForEach(PreviewStates.introductionPermissions, id: \.name) { sample in
          ForEach(sample.state) { permission in
            PermissionEnd(standing: permission.standing)
          }
        }
      }
      .padding()
      .background(Colors.page)
    }
  }
#endif
