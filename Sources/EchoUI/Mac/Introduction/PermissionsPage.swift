import SwiftUI

/// The middle of the introduction's Allow page on the Mac: the permissions macOS asks for in one list, done in order.
/// The one to do now is plain, with a spinner once it was asked for; one that is on has its tick, and any other is
/// quieter. The page's main button does what the one to do now needs, and a click on a row still off asks for its own.
struct PermissionsPage: View {
  let permissions: [MacPermissionState]
  let send: (SettingsEvent) -> Void

  var body: some View {
    IntroductionList {
      ForEach(permissions) { permission in
        PermissionAsk(permission: permission, send: send)
      }
    }
  }
}

#if DEBUG
  #Preview("In every standing, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.introductionPermissions, id: \.name) { sample in
          PermissionsPage(permissions: sample.state) { _ in }
        }
      }
      .frame(width: PreviewStates.introductionBox.width)
      .padding()
      .background(Colors.page)
    }
  }
#endif
