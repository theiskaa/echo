import SwiftUI

/// A colour to choose as the status colour: a tile of it with Echo's mark on it, as the menu bar shows it, and its name
/// under it; the one chosen outlined in the accent, its name heavier. The one macOS chooses is every colour at once, as
/// macOS draws its own.
struct StatusColorTile: View {
  let choice: StatusColorState.Choice
  let isChosen: Bool
  let choose: () -> Void

  var body: some View {
    Button(action: choose) {
      VStack(spacing: SettingsLayout.colorGap) {
        RoundedRectangle(cornerRadius: SettingsLayout.colorTileRadius, style: .continuous)
          .fill(choice.color.swatch)
          .strokeBorder(Colors.controlStroke, lineWidth: ControlLayout.hairline)
          .frame(width: SettingsLayout.colorTile, height: SettingsLayout.colorTile)
          .overlay {
            StatusMark(height: SettingsLayout.colorMark, ink: choice.color.markInk)
          }
          .padding(SettingsLayout.colorRoom)
          .overlay {
            RoundedRectangle(
              cornerRadius: SettingsLayout.colorTileRadius + SettingsLayout.colorRoom,
              style: .continuous
            )
            .strokeBorder(Color.accentColor, lineWidth: SettingsLayout.chosenLine)
            .opacity(isChosen ? 1 : 0)
          }
        Text(choice.name)
          .font(isChosen ? Typography.settingsCaptionChosen : Typography.settingsCaption)
          .foregroundStyle(isChosen ? HierarchicalShapeStyle.primary : .secondary)
          .lineLimit(1)
          .minimumScaleFactor(SettingsLayout.thisMacLeastScale)
      }
      .frame(maxWidth: .infinity)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .help(choice.title)
    .accessibilityLabel(choice.title)
    .accessibilityAddTraits(isChosen ? .isSelected : [])
  }
}

#if DEBUG
  #Preview("Each colour, purple chosen, light and dark") {
    LightAndDark(alignment: .top) {
      HStack(spacing: .zero) {
        ForEach(PreviewStates.statusColor.choices, id: \.color) { choice in
          StatusColorTile(choice: choice, isChosen: choice.color == .purple) {}
        }
      }
      .sampleSettings()
    }
  }
#endif
