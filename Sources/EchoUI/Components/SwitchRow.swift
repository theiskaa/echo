import SwiftUI

/// A ``FormRow`` that ends in the system's own switch.
struct SwitchRow: View {
  let row: SwitchRowState
  /// Its icon's look, where its symbol stands on a section's icon of its own; nil for the group's look.
  var icon: TileLook?
  let set: (Bool) -> Void

  var body: some View {
    FormRow(symbol: row.symbol, icon: icon, tint: row.tint, title: row.title, detail: row.detail) {
      Toggle(row.title, isOn: Binding(get: { row.isOn }, set: { set($0) }))
        .toggleStyle(.switch)
        .controlSize(.small)
        .labelsHidden()
        .disabled(!row.isEnabled)
    }
  }
}

#if DEBUG
  #Preview("On and off, in the Mac's Settings") {
    FormGroup(look: .card) {
      SwitchRow(row: PreviewStates.settingsSharing.share) { _ in }
      SwitchRow(row: PreviewStates.settingsKeyboard.systemShortcuts) { _ in }
    }
    .padding()
    .frame(width: SettingsLayout.column)
    .background(Colors.card)
  }
#endif
