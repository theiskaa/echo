import SwiftUI

/// This Mac, heading its Settings: its icon, its name, and the line on where it stands, after a green dot where it
/// says whether the Mac is shared; and Edit… at its end where it has one. It draws no ground of its own: Sharing sets
/// it in a group of its own, and its round tile and words line up with a row's. The editor Edit… opens hangs from the
/// button (``editor``).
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
            StateDot(color: isLive ? Colors.live : Colors.resting)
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
          .buttonStyle(.capsule(.quiet, .small))
          .modifier(editor)
      }
    }
    .padding(inset)
    .frame(minHeight: look.summaryHeight)
    .accessibilityElement(children: summary.edit == nil ? .combine : .contain)
  }
}

#if DEBUG
  #Preview("This Mac at the top of its Settings, light and dark") {
    LightAndDark(alignment: .top) {
      FormGroup(look: .card) {
        DeviceSummaryCard(
          summary: PreviewStates.settingsSharing.summary,
          inset: FormLook.card.rowInset,
          editor: EmptyModifier()
        )
      }
      .padding()
      .frame(width: SettingsLayout.column)
      .background(Colors.card)
    }
  }
#endif
