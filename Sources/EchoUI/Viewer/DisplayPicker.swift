import SwiftUI

/// The displays to choose from, a checkmark on the one shown, as in any menu of choices: in the display's own menu on
/// the controls, and among the folded menu's items.
struct DisplayPicker: View {
  let state: ViewerChromeState
  /// The shown display's name.
  let shown: String
  let send: (MainEvent) -> Void

  var body: some View {
    Picker(shown, selection: Binding(get: { state.shownDisplay }, set: choose)) {
      ForEach(Array(state.displays.enumerated()), id: \.offset) { index, name in
        Text(name)
          .tag(index)
      }
    }
    .pickerStyle(.inline)
    .labelsHidden()
  }

  // Chooses the display at `index` in the list shown, by its id.
  private func choose(_ index: Int) {
    if state.displayIDs.indices.contains(index) {
      send(.viewer(.showDisplay(state.displayIDs[index])))
    }
  }
}

#if DEBUG
  #Preview("The displays in their menu, the one shown checked") {
    let state = PreviewStates.controlling
    if let shown = state.shownDisplayName {
      Menu(shown) {
        DisplayPicker(state: state, shown: shown) { _ in }
      }
      .padding()
    }
  }
#endif
