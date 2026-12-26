import SwiftUI

/// The displays to choose from, a checkmark on the one shown, as in any menu of choices: in a menu of their own, as the
/// display's button opens on iOS (``DisplayButton``), and under their title in the one menu the controls fold into in
/// the Mac's window.
struct DisplayPicker: View {
  let state: ViewerChromeState
  /// Whether their title stands over them, as among other items.
  var titled = false
  let send: (MainEvent) -> Void

  var body: some View {
    Picker(state.displayMenu, selection: Binding(get: { state.shownDisplay }, set: choose)) {
      ForEach(Array(state.displays.enumerated()), id: \.offset) { index, name in
        Text(name)
          .tag(index)
      }
    }
    .pickerStyle(.inline)
    .labelsVisibility(titled ? .automatic : .hidden)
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
        DisplayPicker(state: state) { _ in }
      }
      .padding()
    }
  }
#endif
