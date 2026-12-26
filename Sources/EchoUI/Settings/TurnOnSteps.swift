import SwiftUI

/// How a permission is turned on, on Permissions: what to do, in order, side by side, each after its number in a
/// quiet circle. VoiceOver reads a step with its number.
struct TurnOnSteps: View {
  let steps: [String]

  var body: some View {
    HStack(alignment: .top, spacing: SettingsLayout.stepsGap) {
      ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
        HStack(alignment: .firstTextBaseline, spacing: SettingsLayout.stepGap) {
          Text(index + 1, format: .number)
            .font(Typography.settingsTurnOnNumber)
            .frame(width: SettingsLayout.stepNumber, height: SettingsLayout.stepNumber)
            .background(Colors.fill, in: Circle())
            .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + SettingsLayout.stepLift }
          Text(step)
            .font(Typography.settingsTurnOnStep)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
      }
    }
    .padding(SettingsLayout.stepsInset)
  }
}

#if DEBUG
  #Preview("Three steps, light and dark") {
    LightAndDark(alignment: .top) {
      FormGroup(title: PreviewStates.settingsPermissions.stepsTitle, look: .settings, rowsLead: .nothing) {
        TurnOnSteps(steps: PreviewStates.settingsPermissions.steps)
      }
      .sampleSettings()
    }
  }
#endif
