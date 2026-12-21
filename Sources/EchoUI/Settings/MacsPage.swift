import SwiftUI

/// Macs: the Macs allowed to open this one and the ones it opens, each with Forget, which asks first, and the other
/// Macs found. A list changes in one soft step as Macs come, go or are forgotten.
struct MacsPage: View {
  let state: MacsPageState
  let send: (SettingsEvent) -> Void
  // The Mac Forget was clicked for, while its question is up.
  @State private var forgetting: RememberedMac?

  var body: some View {
    VStack(alignment: .leading, spacing: SettingsLayout.partGap) {
      MacCards(
        list: state.allowed,
        forget: state.forget,
        hear: { send(.letHear($0, $1)) },
        unlock: { send(.letUnlock($0, $1)) }
      ) { forgetting = $0 }
      MacCards(list: state.opened, forget: state.forget) { forgetting = $0 }
      MacCards(list: state.others, forget: state.forget) { forgetting = $0 }
    }
    .forgetQuestion($forgetting, forget: state.forget, send: send)
    .animation(Motion.strong(Motion.crossFade), value: state)
  }
}

#if DEBUG
  #Preview("Each list, with Macs") {
    MacsPage(state: PreviewStates.settingsMacs) { _ in }
      .sampleColumn()
  }

  #Preview("Each list empty, dark") {
    MacsPage(state: PreviewStates.settingsNoMacs) { _ in }
      .sampleColumn()
      .preferredColorScheme(.dark)
  }
#endif
