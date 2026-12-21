import SwiftUI

/// A Mac in one of Macs' lists in Settings: its icon, its name, a line, Sound where it may be let hear this Mac, Unlock
/// where it may be let unlock this Mac, and Forget where it can be forgotten.
struct RememberedMacRow: View {
  let mac: RememberedMac
  /// "Forget".
  let forget: String
  /// Receives the Mac as Forget is clicked, which asks before it is forgotten.
  let ask: (RememberedMac) -> Void
  /// Receives the Mac's row and whether it may hear this Mac, as Sound is switched.
  var hear: (String, Bool) -> Void = { _, _ in }
  /// Receives the Mac's row and whether it may unlock this Mac, as Unlock is switched.
  var unlock: (String, Bool) -> Void = { _, _ in }

  var body: some View {
    FormRow(symbol: mac.symbol, isDevice: true, title: mac.name, detail: mac.detail) {
      HStack(spacing: Spacing.m) {
        if let sound = mac.sound {
          toggle(sound, hear)
        }
        if let switched = mac.unlock {
          toggle(switched, unlock)
        }
        if mac.forgetEvent != nil {
          Button(forget) { ask(mac) }
            .formButton(.quiet)
        }
      }
    }
  }

  private func toggle(_ toggle: RememberedMac.Switch, _ change: @escaping (String, Bool) -> Void) -> some View {
    Toggle(toggle.title, isOn: Binding(get: { toggle.isOn }, set: { change(toggle.row, $0) }))
      .toggleStyle(.switch)
      .controlSize(.small)
      .accessibilityLabel(toggle.label)
  }
}

#if DEBUG
  #Preview("A Mac that can be forgotten and let hear, and one that can't, in the Mac's Settings") {
    FormGroup(look: .card) {
      ForEach(PreviewStates.settingsMacs.allowed.macs + PreviewStates.settingsMacs.others.macs) { mac in
        RememberedMacRow(mac: mac, forget: PreviewStates.settingsMacs.forget) { _ in }
      }
    }
    .padding()
    .frame(width: SettingsLayout.column)
    .background(Colors.settingsPane)
  }

  #Preview("Let hear, dark") {
    FormGroup(look: .card) {
      ForEach(PreviewStates.settingsMacs.allowed.macs) { mac in
        RememberedMacRow(mac: mac, forget: PreviewStates.settingsMacs.forget) { _ in }
      }
    }
    .padding()
    .frame(width: SettingsLayout.column)
    .background(Colors.settingsPane)
    .preferredColorScheme(.dark)
  }
#endif
