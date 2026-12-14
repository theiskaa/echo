import SwiftUI

/// The device the person is at, heading Settings: its icon, its name, and the line on where it stands, after a green
/// dot where it says whether the device is shared; and Edit… at its end where it has one. It draws no ground of its
/// own: iOS's first page and the Mac's Sharing set it in a group of its own, and its round tile and words line up with
/// a row's. The editor Edit… opens hangs from the button (``editor``).
struct DeviceSummaryCard<Editor: ViewModifier>: View {
  let summary: DeviceSummary
  /// Its inset, a group's row's.
  let inset: EdgeInsets
  /// Receives Edit…, where the card has it.
  var edit: () -> Void = {}
  /// What hangs from Edit…, such as the editor it opens over the card on the Mac.
  let editor: Editor
  @Environment(\.formLook) private var look
  // How much the rows' tiles have grown with text, which its tile grows by too, so the two stay in line.
  @ScaledMetric(relativeTo: FormLook.tileGrowth) private var tileScale: CGFloat = 1

  var body: some View {
    HStack(spacing: look.tileGap) {
      Tile(
        symbol: summary.symbol,
        side: look.summaryTile * tileScale,
        iconSize: look.summaryTile * FormLook.deviceSymbolShare * tileScale
      )
      VStack(alignment: .leading, spacing: Spacing.xxs) {
        Text(summary.name)
          .font(look.summaryName)
        HStack(spacing: ControlLayout.dotGap) {
          if let isLive = summary.isLive {
            StateDot(color: isLive ? Palette.live : Palette.resting)
          }
          Text(summary.status)
            .font(look.detail)
            .foregroundStyle(.secondary)
        }
      }
      .lineLimit(1)
      Spacer(minLength: 0)
      if let title = summary.edit {
        Button(title, action: edit)
          .formButton(.quiet)
          .modifier(editor)
      }
    }
    .padding(inset)
    .frame(minHeight: look.summaryHeight)
    .accessibilityElement(children: summary.edit == nil ? .combine : .contain)
  }
}

extension DeviceSummaryCard where Editor == EmptyModifier {
  /// A card with nothing hanging from Edit…, as iOS's, whose Edit… opens a page.
  ///
  /// - Parameters:
  ///   - summary: The device.
  ///   - inset: Its inset, a group's row's.
  ///   - edit: Receives Edit…, where the card has it.
  init(summary: DeviceSummary, inset: EdgeInsets, edit: @escaping () -> Void = {}) {
    self.init(summary: summary, inset: inset, edit: edit, editor: EmptyModifier())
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
