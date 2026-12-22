import SwiftUI

/// A row of Setup under what is left: what it is about, and at its end a tick once it is done, or its button.
struct SetupRow: View {
  let row: SetupRowState
  let send: (SettingsEvent) -> Void

  var body: some View {
    FormRow(symbol: row.symbol, isDevice: true, title: row.title, detail: row.detail) {
      switch row.end {
      case .nothing:
        EmptyView()
      case .done(let done):
        OnStatus(text: done, tick: Colors.label)
      case .action(let action):
        Button(action.title) { send(action.event) }
          .buttonStyle(.capsule)
      }
    }
  }
}

#if DEBUG
  #Preview("Each end") {
    FormGroup(look: .card, rowsLead: .device) {
      ForEach(PreviewStates.setup.allowed + PreviewStates.setup.devices) { row in
        SetupRow(row: row) { _ in }
      }
      SetupRow(row: PreviewStates.setupNoMacs) { _ in }
    }
    .padding()
    .frame(width: SettingsLayout.setupWidth)
  }
#endif
