import SwiftUI

/// One thing a paired device may do on this Mac, as a switch on its card: its symbol and its word, checked and tinted
/// while it may. It is as wide off as on, what it says in its middle, so a press moves no chip beside it.
struct MayChip: View {
  let chip: PairedMacState.Chip
  let press: () -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    Button(action: press) {
      label(checked: true)
        .hidden()
        .overlay { label(checked: chip.isOn) }
        .padding(.horizontal, SettingsLayout.chipInset)
        .frame(height: SettingsLayout.chipHeight)
        .background(chip.isOn ? Colors.paletteTint : Colors.fill, in: Capsule())
        .contentShape(Capsule())
    }
    .buttonStyle(.plain)
    .animation(reduceMotion ? nil : Motion.stateChange, value: chip)
    .accessibilityRepresentation {
      Toggle(chip.title, isOn: Binding(get: { chip.isOn }, set: { _ in press() }))
    }
  }

  private func label(checked: Bool) -> some View {
    HStack(spacing: SettingsLayout.chipSymbolGap) {
      Image(systemName: chip.symbol)
        .symbolVariant(.fill)
        .font(Typography.settingsChipSymbol)
      Text(chip.title)
        .font(Typography.settingsChip)
        .lineLimit(1)
      if checked {
        Image(systemName: Self.check)
          .font(Typography.settingsChipSymbol)
          .foregroundStyle(Color.accentColor)
      }
    }
    .foregroundStyle(Colors.label)
  }

  private static let check = "checkmark"
}

#if DEBUG
  #Preview("On and off, light and dark") {
    LightAndDark {
      VStack(alignment: .leading, spacing: SettingsLayout.chipGap) {
        ForEach(PreviewStates.settingsMacs.macs) { mac in
          HStack(spacing: SettingsLayout.chipGap) {
            ForEach(mac.chips, id: \.title) { chip in
              MayChip(chip: chip) {}
            }
          }
        }
      }
      .sampleOver(Colors.settingsGroup)
    }
  }
#endif
