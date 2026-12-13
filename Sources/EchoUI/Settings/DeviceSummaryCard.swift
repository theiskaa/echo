import SwiftUI

/// The device the person is at, heading Settings: its icon, its name, and the line on where it stands, after a green
/// dot where it says whether the device is shared; and Edit… at its end where it has one. It draws no ground of its
/// own: iOS's first page sets it in a group, as its other rows, and its round tile and words line up with theirs.
struct DeviceSummaryCard: View {
  let summary: DeviceSummary
  /// Its inset, a group's row's.
  let inset: EdgeInsets
  /// Receives Edit…, where the card has it.
  var edit: () -> Void = {}
  @Environment(\.formLook) private var look
  // How much the rows' tiles have grown with text, which its tile grows by too, so the two stay in line.
  @ScaledMetric(relativeTo: FormLook.tileGrowth) private var tileScale: CGFloat = 1

  var body: some View {
    HStack(spacing: FormLook.rowGap) {
      Tile(
        symbol: summary.symbol,
        side: look.tile * tileScale,
        iconSize: look.tile * FormLook.deviceSymbolShare * tileScale
      )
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
