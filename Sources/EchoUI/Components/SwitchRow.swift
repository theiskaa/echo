import SwiftUI

/// A ``FormRow`` that ends in the system's own switch. VoiceOver comes to the switch alone, named by the row's words.
struct SwitchRow: View {
  let row: SwitchRowState
  /// Whether its symbol is a device's, as this Mac's, which keeps a tile of its own.
  var isDevice = false
  let set: (Bool) -> Void

  var body: some View {
    FormRow(symbol: row.symbol, tint: row.tint, isDevice: isDevice, title: row.title, detail: row.detail) {
      Toggle(row.title, isOn: Binding(get: { row.isOn }, set: { set($0) }))
        .toggleStyle(.switch)
        .controlSize(.small)
        .labelsHidden()
        .disabled(!row.isEnabled)
        .rowSpoken(row.title, detail: row.detail)
        .padding(.trailing, ControlLayout.switchOverhang)
    }
    .spokenByControl()
  }
}

#if DEBUG
  #Preview("On and off, in the Mac's Settings") {
    FormGroup(look: .settings, rowsLead: .nothing) {
      SwitchRow(row: PreviewStates.settingsGeneral.openAtLogin) { _ in }
      SwitchRow(row: PreviewStates.settingsKeyboard.systemShortcuts) { _ in }
    }
    .sampleSettings()
  }
#endif
