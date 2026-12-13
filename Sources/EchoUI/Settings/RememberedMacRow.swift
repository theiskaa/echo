import SwiftUI

/// A Mac in one of Macs' lists in Settings: its icon, its name, a line, and Forget where it can be forgotten.
struct RememberedMacRow: View {
  let mac: RememberedMac
  /// "Forget".
  let forget: String
  /// Receives the Mac as Forget is clicked, which asks before it is forgotten.
  let ask: (RememberedMac) -> Void

  var body: some View {
    FormRow(symbol: mac.symbol, isDevice: true, title: mac.name, detail: mac.detail) {
      if mac.forgetEvent != nil {
        Button(forget) { ask(mac) }
          .buttonStyle(.capsule(.quiet, .small))
      }
    }
  }
}

#if DEBUG
  #Preview("A Mac that can be forgotten, and one that can't, in the Mac's Settings") {
    FormGroup(look: .card) {
      ForEach(PreviewStates.settingsMacs.allowed.macs + PreviewStates.settingsMacs.others.macs) { mac in
        RememberedMacRow(mac: mac, forget: PreviewStates.settingsMacs.forget) { _ in }
      }
    }
    .padding()
    .frame(width: SettingsLayout.column)
    .background(Palette.settingsGround)
  }
#endif
