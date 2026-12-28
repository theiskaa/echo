import SwiftUI

/// Save Energy on Picture: its leaf on a green tile, what it does, and before its switch the most frames a second
/// without it and while it saves. The numbers are drawn only; the line under
/// the name, which VoiceOver says for the switch, has them.
struct SaveEnergyRow: View {
  let state: PicturePageState
  let set: (Bool) -> Void

  var body: some View {
    FormRow(
      symbol: state.saveEnergy.symbol,
      icon: state.saveEnergy.tint?.tile,
      title: state.saveEnergy.title,
      detail: state.saveEnergy.detail
    ) {
      HStack(spacing: SettingsLayout.rowGap) {
        frames
        Toggle(state.saveEnergy.title, isOn: Binding(get: { state.saveEnergy.isOn }, set: { set($0) }))
          .toggleStyle(.switch)
          .controlSize(.small)
          .labelsHidden()
          .disabled(!state.saveEnergy.isEnabled)
          .rowSpoken(state.saveEnergy.title, detail: state.saveEnergy.detail)
      }
    }
    .spokenByControl()
  }

  private var frames: some View {
    HStack(spacing: SettingsLayout.framesGap) {
      Text(state.usualFrames)
      Image(systemName: "arrow.right")
        .font(Typography.settingsFramesArrow)
        .foregroundStyle(Colors.tertiaryLabel)
      Text(state.savedFrames)
    }
    .font(Typography.settingsFrames)
    .foregroundStyle(Colors.secondaryLabel)
    .lineLimit(1)
    .fixedSize()
    .padding(.horizontal, SettingsLayout.framesInset)
    .frame(height: SettingsLayout.framesHeight)
    .background(Colors.fill, in: Capsule())
    .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("On and off, light and dark") {
    let off = PreviewStates.variant(PreviewStates.settingsPicture) { $0.saveEnergy.isOn = false }
    LightAndDark(alignment: .top) {
      FormGroup(look: .settings, rowsLead: .icon) {
        SaveEnergyRow(state: PreviewStates.settingsPicture) { _ in }
        SaveEnergyRow(state: off) { _ in }
      }
      .sampleSettings()
    }
  }
#endif
