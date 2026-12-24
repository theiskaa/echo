import SwiftUI

/// A paired Mac's card in Settings: its icon, its name and what it may do on this Mac; under a line, whether this Mac
/// opens it, and where; and a pill for each thing it is let do. The menu in its corner ends either way the two are
/// paired, after asking. It grows to its neighbour's height, its pills at its foot.
struct MacCard: View {
  let mac: MacCardState
  let send: (SettingsEvent) -> Void
  /// Receives what was chosen in the menu, which asks before it does it.
  let ask: (MacForgetState) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: SettingsLayout.cardPartGap) {
      header
        .frame(maxHeight: hasPills ? .infinity : nil, alignment: .top)
      if let opened = mac.opened {
        VStack(alignment: .leading, spacing: SettingsLayout.cardLineGap) {
          Divider()
          Text(opened)
            .font(Typography.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .help(opened)
        }
      }
      if hasPills {
        HStack(spacing: Spacing.s) {
          if let sound = mac.sound {
            pill(sound, SettingsEvent.letHear)
          }
          if let unlock = mac.unlock {
            pill(unlock, SettingsEvent.letUnlock)
          }
        }
      }
    }
    .padding(SettingsLayout.cardInset)
    .frame(maxHeight: .infinity, alignment: .top)
    .panelGround()
    .accessibilityElement(children: .contain)
    .accessibilityLabel(mac.name)
  }

  private var header: some View {
    HStack(spacing: SettingsLayout.rowGap) {
      Tile(symbol: mac.symbol, side: SettingsLayout.cardTile, iconSize: SettingsLayout.cardSymbol)
      VStack(alignment: .leading, spacing: Typography.lineGap) {
        Text(mac.name)
          .font(Typography.headline)
          .lineLimit(SettingsLayout.cardNameLines)
        Text(mac.detail)
          .font(Typography.caption)
          .foregroundStyle(.secondary)
          .lineLimit(1)
      }
      Spacer(minLength: 0)
      Menu {
        ForEach(mac.forgets, id: \.title) { forget in
          Button(forget.title, role: .destructive) { ask(forget) }
        }
      } label: {
        Image(systemName: "ellipsis")
      }
      .menuStyle(.button)
      .menuIndicator(.hidden)
      .buttonStyle(GlyphButtonStyle())
      .fixedSize()
      .accessibilityLabel(mac.menuLabel)
    }
  }

  private func pill(_ state: MacCardState.Switch, _ change: @escaping (String, Bool) -> SettingsEvent) -> some View {
    Toggle(isOn: Binding(get: { state.isOn }, set: { send(change(mac.id, $0)) })) {
      Label(state.shown, systemImage: state.symbol)
    }
    .toggleStyle(PillToggleStyle())
    .accessibilityLabel(state.label)
    .accessibilityInputLabels([state.shown, state.title, state.label])
  }

  private var hasPills: Bool {
    mac.sound != nil || mac.unlock != nil
  }
}

#if DEBUG
  #Preview("Paired both ways, let in to watch, an iPad, and only opened from here, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: SettingsLayout.cardGap) {
        ForEach(PreviewStates.settingsMacs.macs) { mac in
          MacCard(mac: mac) { _ in
          } ask: { _ in
          }
        }
      }
      .sampleColumn()
    }
  }
#endif
