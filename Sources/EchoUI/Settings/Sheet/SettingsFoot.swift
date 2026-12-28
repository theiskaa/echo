import SwiftUI

/// The foot of Settings' first page on iOS: the app's name and version, and a line on what Echo is under them, small
/// and quiet in the page's middle, where iOS's own apps say what they are.
struct SettingsFoot: View {
  /// "Echo 0.1.0".
  let title: String
  /// What Echo is, in a sentence or two.
  let note: String
  // The most its lines take across, growing with the text so larger words break where the standard size's do.
  @ScaledMetric(relativeTo: .footnote) private var width = SettingsLayout.footWidth

  var body: some View {
    VStack(spacing: Spacing.xxs) {
      Text(title)
        .font(Typography.caption)
        .fontWeight(.semibold)
      Text(note)
        .font(Typography.caption)
    }
    .foregroundStyle(Colors.secondaryLabel)
    .multilineTextAlignment(.center)
    .frame(maxWidth: width)
    .frame(maxWidth: .infinity)
    .padding(.top, Spacing.s)
    .accessibilityElement(children: .combine)
  }
}

#if DEBUG
  #Preview("Echo's name, version and line, light and dark") {
    LightAndDark(alignment: .top) {
      SettingsFoot(title: PreviewStates.mobileSettings.aboutTitle, note: PreviewStates.mobileSettings.aboutNote)
        .sampleColumn(on: Colors.page)
    }
  }
#endif
