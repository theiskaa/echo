import SwiftUI

/// What stands on Devices while nothing is paired: that nothing is, how a device gets there, and the button that shows
/// the code an iPhone or iPad scans.
struct NoDevices: View {
  let state: NoDevicesState
  let pair: () -> Void

  var body: some View {
    VStack(spacing: Spacing.m) {
      VStack(spacing: Spacing.xs) {
        Text(state.title)
          .font(Typography.settingsHead)
        Text(state.detail)
          .font(Typography.settingsDetail)
          .foregroundStyle(Colors.secondaryLabel)
      }
      .accessibilityElement(children: .combine)
      Button(state.pair, action: pair)
        .buttonStyle(.capsule(.quiet, .small))
        .disabled(!state.isEnabled)
    }
    .multilineTextAlignment(.center)
    .frame(maxWidth: .infinity)
    .padding(.vertical, SettingsLayout.emptyInset)
  }
}

#if DEBUG
  #Preview("Nothing paired") {
    FormGroup(look: .settings, rowsLead: .nothing) {
      NoDevices(state: PreviewStates.settingsNoMacs.empty) {}
    }
    .sampleSettings()
  }
#endif
