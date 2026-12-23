import SwiftUI

/// A problem as its own row under the switch it belongs to, in a ``FormGroup``: a warning in a tile's width, so the
/// line starts under the names, one line, and the step that fixes it.
struct WarningRow: View {
  let row: WarningRowState
  /// Whether the rows beside it lead with devices' tiles, so its line starts under their names.
  var underDevices = false
  let send: (SettingsEvent) -> Void
  @Environment(\.formLook) private var look

  var body: some View {
    HStack(spacing: look.tileGap) {
      Image(systemName: "exclamationmark.triangle.fill")
        .font(.system(size: ControlLayout.warningSymbol))
        .symbolRenderingMode(.multicolor)
        .frame(width: underDevices ? look.deviceTile : look.tile)
        .accessibilityHidden(true)
      Text(row.text)
        .font(Typography.small)
        .fixedSize(horizontal: false, vertical: true)
      Spacer(minLength: Spacing.s)
      if let action = row.action {
        Button(action.title) { send(action.event) }
          .buttonStyle(.capsule(.quiet, .small))
      }
    }
    .padding(look.rowInset)
    .frame(minHeight: look.rowHeight)
    .accessibilityElement(children: .contain)
  }
}

#if DEBUG
  #Preview("Under the share switch, in the Mac's Settings and beside devices") {
    let problem = PreviewStates.cantListen
    VStack(spacing: Spacing.l) {
      FormGroup(look: .card) {
        SwitchRow(row: PreviewStates.settingsSharing.share) { _ in }
        WarningRow(row: problem) { _ in }
      }
      FormGroup(look: .card, rowsLead: .device) {
        SwitchRow(row: PreviewStates.shareBesideDevices, isDevice: true) { _ in }
        WarningRow(row: problem, underDevices: true) { _ in }
      }
    }
    .padding()
    .frame(width: SettingsLayout.formWidth)
  }
#endif
