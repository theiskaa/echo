import SwiftUI

/// The displays to choose from, a checkmark on the one shown, as in any menu of choices: in the display's own menu on
/// the controls, and among the folded menu's items.
struct DisplayPicker: View {
  let state: ViewerChromeState
  /// The shown display's name.
  let shown: String
  let send: (MainEvent) -> Void

  var body: some View {
    Picker(shown, selection: Binding(get: { state.shownDisplay }, set: { send(.viewer(.showDisplay($0))) })) {
      ForEach(Array(state.displays.enumerated()), id: \.offset) { index, name in
        Text(name)
          .tag(index)
      }
    }
    .pickerStyle(.inline)
    .labelsHidden()
  }
}
