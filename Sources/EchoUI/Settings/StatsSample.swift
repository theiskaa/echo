import SwiftUI

/// The stats as they show over a picture, drawn over their switch on Picture with made-up measures, in two columns on
/// a dark ground that stands for the picture; fainter while the switch is off. A drawing only: VoiceOver passes it by,
/// as the switch's line says what the stats are.
struct StatsSample: View {
  let lines: [StatsLine]
  /// Whether the stats show over a picture.
  let isOn: Bool

  var body: some View {
    StatsView(state: StatsState(lines: lines), columns: SettingsLayout.statsColumns)
      .opacity(isOn ? 1 : SettingsLayout.statsOff)
      .padding(.vertical, SettingsLayout.statsRoom)
      .frame(maxWidth: .infinity)
      .background(Colors.settingsPicture, in: .rect(cornerRadius: SettingsLayout.insetRadius, style: .continuous))
      .padding(SettingsLayout.statsInset)
      .accessibilityHidden(true)
      .animation(Motion.strong(Motion.crossFade), value: isOn)
  }
}

#if DEBUG
  #Preview("Shown and not, light and dark") {
    LightAndDark(alignment: .top) {
      FormGroup(look: .settings, rowsLead: .nothing) {
        StatsSample(lines: PreviewStates.settingsPicture.stats, isOn: true)
        StatsSample(lines: PreviewStates.settingsPicture.stats, isOn: false)
      }
      .sampleSettings()
    }
  }
#endif
