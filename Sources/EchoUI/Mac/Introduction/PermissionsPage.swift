import SwiftUI

/// The middle of the introduction's Allow page on the Mac: the permissions macOS asks for in one list, done in order.
/// The one to do now is plain, with a spinner once it was asked for; one that is on has its tick, and one whose turn
/// hasn't come is quieter. The page's main button does what the one to do now needs, so none has a button.
struct PermissionsPage: View {
  let permissions: [MacPermissionState]

  var body: some View {
    IntroductionList {
      ForEach(permissions) { permission in
        IntroductionRow(
          symbol: permission.symbol,
          tile: permission.tile,
          title: permission.title,
          detail: permission.detail,
          isDimmed: permission.isWaiting
        ) {
          PermissionEnd(standing: permission.standing)
        }
        // Offered less than its words need, as where they wrap, a row would close up on them.
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
      }
    }
  }
}

#if DEBUG
  #Preview("None on, one asked for, one on, and both, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.introductionPermissions, id: \.name) { sample in
          PermissionsPage(permissions: sample.state)
        }
      }
      .frame(width: PreviewStates.introductionBox.width)
      .padding()
      .background(Colors.page)
    }
  }
#endif
