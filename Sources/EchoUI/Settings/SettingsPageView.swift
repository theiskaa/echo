import SwiftUI

/// A section's page in the Mac's Settings, as wide as the window leaves it.
struct SettingsPageView: View {
  let page: SettingsContent
  let send: (SettingsEvent) -> Void

  var body: some View {
    Group {
      switch page {
      case .thisMac(let thisMac):
        ThisMacPage(state: thisMac, send: send)
      case .general(let general):
        GeneralPage(state: general, send: send)
      case .macs(let macs):
        MacsPage(state: macs, send: send)
      case .picture(let picture):
        PicturePage(state: picture) { send(.picture($0)) }
      case .keyboard(let keyboard):
        KeyboardPage(state: keyboard, send: send)
      case .permissions(let permissions):
        SettingsPermissionsPage(state: permissions, send: send)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}

#if DEBUG
  #Preview("Every section's page") {
    ScrollView {
      VStack(spacing: Spacing.xxxl) {
        ForEach(PreviewStates.settingsSections, id: \.name) { sample in
          SettingsPageView(page: sample.state.page) { _ in }
        }
      }
    }
    .sampleSettings()
    .frame(height: SettingsLayout.window.height)
  }
#endif
