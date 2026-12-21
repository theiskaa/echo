import SwiftUI

/// One Mac's card in Settings: its icon, its name and what it may do or where it is, and a pill for each thing it is
/// let do. Forget, which asks first, is in the card's menu beside pills, and a button on a card without any.
struct MacCard: View {
  let mac: RememberedMac
  /// "Forget".
  let forget: String
  /// Receives the Mac as Forget is chosen, which asks before it is forgotten.
  let ask: (RememberedMac) -> Void
  /// Receives the Mac's row and whether it may hear this Mac, as Sound is pressed.
  var hear: (String, Bool) -> Void = { _, _ in }
  /// Receives the Mac's row and whether it may unlock this Mac, as Unlock is pressed.
  var unlock: (String, Bool) -> Void = { _, _ in }

  var body: some View {
    VStack(spacing: SettingsLayout.cardPillsGap) {
      HStack(spacing: SettingsLayout.rowGap) {
        Tile(symbol: mac.symbol, side: SettingsLayout.cardTile, iconSize: SettingsLayout.cardSymbol)
        VStack(alignment: .leading, spacing: Typography.lineGap) {
          Text(mac.name)
            .font(Typography.headline)
            .help(mac.name)
          Text(mac.detail)
            .font(Typography.caption)
            .foregroundStyle(.secondary)
            .truncationMode(.middle)
            .help(mac.detail)
        }
        .lineLimit(1)
        Spacer(minLength: 0)
        if mac.forgetEvent != nil {
          forgetting
        }
      }
      if hasPills {
        HStack(spacing: Spacing.s) {
          if let sound = mac.sound {
            pill(sound, hear)
          }
          if let unlocking = mac.unlock {
            pill(unlocking, unlock)
          }
        }
      }
    }
    .padding(SettingsLayout.cardInset)
    .panelGround()
    .accessibilityElement(children: .contain)
    .accessibilityLabel(mac.name)
  }

  @ViewBuilder private var forgetting: some View {
    if hasPills {
      Menu {
        Button(forget, role: .destructive) { ask(mac) }
      } label: {
        Image(systemName: "ellipsis")
      }
      .menuStyle(.button)
      .menuIndicator(.hidden)
      .buttonStyle(GlyphButtonStyle())
      .fixedSize()
      .accessibilityLabel(mac.menuLabel)
    } else {
      Button(forget) { ask(mac) }
        .buttonStyle(.capsule(.quiet, .small))
    }
  }

  private func pill(_ state: RememberedMac.Switch, _ change: @escaping (String, Bool) -> Void) -> some View {
    Toggle(isOn: Binding(get: { state.isOn }, set: { change(state.row, $0) })) {
      Label(state.shown, systemImage: state.symbol)
    }
    .toggleStyle(PillToggleStyle())
    .accessibilityLabel(state.label)
  }

  private var hasPills: Bool {
    mac.sound != nil || mac.unlock != nil
  }
}

#if DEBUG
  #Preview("Let do two things, one, and none, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: SettingsLayout.cardGap) {
        ForEach(PreviewStates.settingsMacs.allowed.macs + PreviewStates.settingsMacs.opened.macs) { mac in
          MacCard(mac: mac, forget: PreviewStates.settingsMacs.forget) { _ in }
        }
      }
      .sampleColumn()
    }
  }
#endif
