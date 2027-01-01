import SwiftUI

/// A paired device on Devices, as a card: its symbol, its name and whether it asks before it opens this Mac, a menu
/// that says whether this Mac opens it and ends either way the two are paired, after asking, and under them a switch
/// for each thing it may do here, or for one that has to ask, that this is chosen then.
struct PairedMacCard: View {
  let mac: PairedMacState
  let send: (SettingsEvent) -> Void
  /// Receives what was chosen in the menu, which asks before it does it.
  let ask: (MacForgetState) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: SettingsLayout.deviceCardPartGap) {
      HStack(spacing: SettingsLayout.deviceCardGap) {
        DeviceSymbol(name: mac.symbol)
          .font(Typography.deviceSymbol)
          .frame(width: SettingsLayout.deviceCardTile, height: SettingsLayout.deviceCardTile)
          .settingsInset()
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: Spacing.xxs) {
          Text(mac.name)
            .font(Typography.settingsCardName)
            .lineLimit(SettingsLayout.deviceNameLines)
          Text(mac.detail)
            .font(Typography.settingsDetail)
            .foregroundStyle(Colors.secondaryLabel)
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        Spacer(minLength: .zero)
        menu
      }
      if !mac.chips.isEmpty {
        HStack(spacing: SettingsLayout.chipGap) {
          ForEach(mac.chips, id: \.title) { chip in
            MayChip(chip: chip) { send(chip.event) }
          }
        }
      }
      if let note = mac.note {
        Text(note)
          .font(Typography.settingsDetail)
          .foregroundStyle(Colors.secondaryLabel)
          // As tall as the switches, so a card in their line is no shorter.
          .frame(minHeight: SettingsLayout.chipHeight)
      }
    }
    .settingsCard()
    .accessibilityElement(children: .contain)
  }

  private var menu: some View {
    Menu {
      if let opened = mac.opened {
        Section(opened) { forgets }
      } else {
        Section { forgets }
      }
    } label: {
      Image(systemName: "ellipsis")
    }
    .menuStyle(.button)
    .menuIndicator(.hidden)
    .buttonStyle(.circle(.quiet, .small))
    .fixedSize()
    .accessibilityLabel(mac.menuLabel)
  }

  private var forgets: some View {
    ForEach(mac.forgets, id: \.title) { forget in
      Button(forget.title, role: .destructive) { ask(forget) }
    }
  }
}

#if DEBUG
  #Preview("Let do both, let in to watch, an iPad, and only opened from here, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: SettingsLayout.cardGap) {
        ForEach(PreviewStates.settingsMacs.macs) { mac in
          PairedMacCard(mac: mac) { _ in
          } ask: { _ in
          }
        }
      }
      .sampleSettings()
    }
  }
#endif
