import SwiftUI

/// The device the person is at, heading Settings: its icon, its name, and the line on where it stands, after a green
/// dot while a Mac is shared; and Edit… at its end where it has one. It draws no ground of its own: the Mac's sidebar
/// sets it on a card, and iOS's first page in a group, as its other rows.
struct DeviceSummaryCard: View {
  let summary: DeviceSummary
  /// Its inset: the sidebar card's, or a group's row's.
  var inset = SettingsLayout.thisMacInset
  /// Receives Edit…, where the card has it.
  var edit: () -> Void = {}

  var body: some View {
    HStack(spacing: MainLayout.iconGap) {
      Tile(symbol: summary.symbol, side: SettingsLayout.thisMacTile, iconSize: ControlLayout.formTileIcon)
      VStack(alignment: .leading, spacing: Spacing.xxs) {
        Text(summary.name)
          .font(Typography.headline)
        HStack(spacing: ControlLayout.dotGap) {
          if let isLive = summary.isLive {
            StateDot(color: isLive ? Palette.live : Palette.resting)
          }
          Text(summary.status)
            .font(Typography.caption)
            .foregroundStyle(.secondary)
        }
      }
      .lineLimit(1)
      Spacer(minLength: 0)
      if let title = summary.edit {
        Button(title, action: edit)
          .buttonStyle(.capsule(.quiet, .small))
      }
    }
    .padding(inset)
    .accessibilityElement(children: summary.edit == nil ? .combine : .contain)
  }
}

#if DEBUG
  #Preview("Shared and not, dark") {
    VStack(spacing: Spacing.m) {
      DeviceSummaryCard(summary: PreviewStates.settingsSidebar.thisMac)
        .cardFace(radius: Radius.group)
      DeviceSummaryCard(summary: PreviewStates.settingsSidebarNotShared.thisMac)
        .cardFace(radius: Radius.group)
    }
    .padding(MainLayout.sidebarInset)
    .frame(width: MainLayout.sidebarWidth)
    .background(Palette.groundRecessed)
    .preferredColorScheme(.dark)
  }

  #Preview("This iPhone at the top of Settings on iOS, light and dark") {
    LightAndDark(alignment: .top) {
      FormGroup(look: .sheet) {
        DeviceSummaryCard(summary: PreviewStates.mobileSettings.device, inset: FormLook.sheet.rowInset)
      }
      .padding(SettingsLayout.columnInset)
      .frame(width: SettingsLayout.column)
      .background(Palette.listGround)
    }
  }
#endif
