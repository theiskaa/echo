import SwiftUI

/// The first row of General in the Mac's Settings: a picture, what it is with a line under it, and a button at the
/// end.
struct PageHead<Picture: View, Ending: View>: View {
  let title: String
  let detail: String
  @ViewBuilder let picture: Picture
  @ViewBuilder let ending: Ending

  var body: some View {
    HStack(spacing: SettingsLayout.headGap) {
      picture
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: Spacing.xxs) {
        Text(title)
          .font(Typography.settingsHead)
          .lineLimit(1)
          .named(title)
        Text(detail)
          .font(Typography.settingsDetail)
          .foregroundStyle(Colors.secondaryLabel)
          .fixedSize(horizontal: false, vertical: true)
      }
      Spacer(minLength: .zero)
      ending
    }
    .padding(SettingsLayout.rowInset)
    .frame(minHeight: SettingsLayout.headHeight)
    .accessibilityElement(children: .contain)
  }
}

#if DEBUG
  #Preview("Echo, with Check Now") {
    let general = PreviewStates.settingsGeneral
    FormGroup(look: .settings, rowsLead: .nothing) {
      PageHead(title: general.version, detail: general.note) {
        AppIconArt(side: SettingsLayout.headIcon)
      } ending: {
        Button(general.check ?? "") {}
          .buttonStyle(.capsule(.quiet, .small))
      }
    }
    .sampleSettings()
  }
#endif
