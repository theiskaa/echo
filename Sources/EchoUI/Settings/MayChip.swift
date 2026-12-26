import SwiftUI

/// One thing a paired device may do on this Mac, as a chip on its card: its symbol and its word, filled while it may,
/// and only outlined while it may not, fainter unless the person asked macOS for more contrast. It shows and can't be
/// pressed; the device's menu changes it.
struct MayChip: View {
  let chip: PairedMacState.Chip
  @Environment(\.colorSchemeContrast) private var contrast

  var body: some View {
    HStack(spacing: SettingsLayout.chipSymbolGap) {
      Image(systemName: chip.symbol)
        .symbolVariant(.fill)
        .font(Typography.settingsChipSymbol)
      Text(chip.title)
        .font(Typography.settingsChip)
        .lineLimit(1)
    }
    .foregroundStyle(chip.isOn ? HierarchicalShapeStyle.primary : .secondary)
    .opacity(chip.isOn || contrast == .increased ? 1 : SettingsLayout.chipOff)
    .padding(.horizontal, SettingsLayout.chipInset)
    .frame(height: SettingsLayout.chipHeight)
    .background(chip.isOn ? Colors.fill : .clear, in: shape)
    .overlay {
      shape
        .strokeBorder(Colors.controlStroke, lineWidth: ControlLayout.hairline)
        .opacity(chip.isOn ? 0 : 1)
    }
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: SettingsLayout.chipRadius, style: .continuous)
  }
}

#if DEBUG
  #Preview("On and off, light and dark") {
    LightAndDark {
      HStack(spacing: SettingsLayout.chipGap) {
        ForEach(PreviewStates.settingsMacs.macs[0].chips, id: \.title) { chip in
          MayChip(chip: chip)
        }
      }
      .sampleOver(Colors.settingsGroup)
    }
  }
#endif
