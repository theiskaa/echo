import SwiftUI

/// Devices: every paired device as a card, two across, with what each may do here, and under them what its menu's
/// Sound and Unlock give it; with none paired, how one gets here in their place. An odd one out leaves the room beside
/// it empty. The cards change in one soft step as devices come, go or are forgotten.
struct MacsPage: View {
  let state: MacsPageState
  let send: (SettingsEvent) -> Void
  // What was chosen in a device's menu, while its question is up.
  @State private var forgetting: MacForgetState?

  var body: some View {
    VStack(alignment: .leading) {
      if state.macs.isEmpty {
        FormGroup(look: .settings, rowsLead: .nothing) {
          NoDevices(state: state.empty) { send(.showPairCode) }
        }
      } else {
        FormGroup(
          title: state.title,
          footnote: state.footnote,
          look: .settings,
          action: state.pair.map { FormAction(title: $0) { send(.showPairCode) } },
          holdsCards: true
        ) {
          VStack(spacing: SettingsLayout.cardGap) {
            // By its place, so forgetting a device makes no line under it anew.
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
              HStack(alignment: .top, spacing: SettingsLayout.cardGap) {
                ForEach(line) { mac in
                  PairedMacCard(mac: mac, send: send) { forgetting = $0 }
                }
                if line.count < SettingsLayout.deviceColumns {
                  Color.clear
                    .frame(maxWidth: .infinity)
                }
              }
              .fixedSize(horizontal: false, vertical: true)
            }
          }
        }
      }
    }
    .forgetQuestion($forgetting, send: send)
    // The question goes with its Mac as that is forgotten in the main window.
    .onChange(of: state) { _, now in
      if forgetting?.isOffered(in: now.macs.flatMap(\.forgets)) == false {
        forgetting = nil
      }
    }
    .pageMotion(state)
  }

  // The devices in lines of two, the cards of a line as tall as each other.
  private var lines: [[PairedMacState]] {
    stride(from: 0, to: state.macs.count, by: SettingsLayout.deviceColumns)
      .map { start in
        Array(state.macs[start...].prefix(SettingsLayout.deviceColumns))
      }
  }
}

#if DEBUG
  #Preview("With devices, light and dark") {
    LightAndDark(alignment: .top) {
      MacsPage(state: PreviewStates.settingsMacs) { _ in }
        .sampleSettings()
    }
  }

  #Preview("With one, and with three") {
    VStack(spacing: Spacing.xl) {
      MacsPage(state: PreviewStates.settingsOneMac) { _ in }
      MacsPage(state: PreviewStates.variant(PreviewStates.settingsMacs) { $0.macs.removeLast() }) { _ in }
    }
    .sampleSettings()
  }

  #Preview("With none") {
    MacsPage(state: PreviewStates.settingsNoMacs) { _ in }
      .sampleSettings()
  }
#endif
