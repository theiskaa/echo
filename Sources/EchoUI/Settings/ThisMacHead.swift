import SwiftUI

/// The head of this Mac's page: macOS's picture of this Mac, and beside it its name in large type, where it stands
/// after a dot, the icon the person chose before the line that says who sees it and the name, and Edit…, which the
/// editor of both hangs from.
struct ThisMacHead: View {
  let state: ThisMacPageState
  let send: (SettingsEvent) -> Void

  var body: some View {
    HStack(spacing: SettingsLayout.macGap) {
      ThisMacPicture(symbol: state.symbol)
      VStack(alignment: .leading, spacing: SettingsLayout.macLineGap) {
        Text(state.name)
          .font(Typography.settingsMacName)
          .lineLimit(SettingsLayout.deviceNameLines)
          .named(state.name)
          .accessibilityAddTraits(.isHeader)
        StateLine(detail: state.standingLine, dot: state.standing.color)
          .font(Typography.settingsMacStanding)
          .foregroundStyle(Colors.secondaryLabel)
        HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
          DeviceSymbol(name: state.symbol)
            .accessibilityHidden(true)
          Text(state.detail)
            .fixedSize(horizontal: false, vertical: true)
        }
        .font(Typography.settingsDetail)
        .foregroundStyle(Colors.secondaryLabel)
        Button(state.edit) { send(.editThisMac) }
          .buttonStyle(.capsule(.quiet, .small))
          .accessibilityLabel(state.editLabel)
          .modifier(ThisMacEditor(editor: state.editor, send: send))
          .padding(.top, SettingsLayout.macEditLift)
      }
      Spacer(minLength: .zero)
    }
    .padding(SettingsLayout.macInset)
    .accessibilityElement(children: .contain)
    .animation(Motion.strong(Motion.crossFade), value: state.standing)
  }
}

#if DEBUG
  #Preview("Shared, and sharing that couldn't start, light and dark") {
    LightAndDark(alignment: .top) {
      FormGroup(look: .settings, rowsLead: .nothing) {
        ThisMacHead(state: PreviewStates.settingsThisMac) { _ in }
        ThisMacHead(state: PreviewStates.settingsCantShare) { _ in }
        ThisMacHead(state: PreviewStates.settingsNotShared) { _ in }
      }
      .sampleSettings()
    }
  }
#endif
