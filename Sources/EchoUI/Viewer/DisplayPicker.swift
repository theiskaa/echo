import SwiftUI

/// The displays to choose from, a checkmark on the one shown, as in any menu of choices, and under them whether the Mac
/// always opens on that one: in a menu of their own, as the display's button opens on iOS (``DisplayButton``), and
/// under their title in the one menu the controls fold into in the Mac's window.
struct DisplayPicker: View {
  let state: ViewerChromeState
  /// Whether their title stands over them, as among other items.
  var titled = false
  let send: (MainEvent) -> Void

  var body: some View {
    Picker(state.displayMenu, selection: Binding(get: { state.shownDisplay }, set: choose)) {
      ForEach(state.displays) { display in
        Text(display.name)
          .tag(display.id)
      }
    }
    .pickerStyle(.inline)
    .labelsVisibility(titled ? .automatic : .hidden)
    Divider()
    Toggle(
      state.alwaysOpenItem,
      isOn: Binding(
        get: { state.opensOnShown },
        set: { send(.viewer(.alwaysOpen(on: $0 ? state.shownDisplay : nil))) }
      )
    )
  }

  private func choose(_ id: UInt32?) {
    if let id {
      send(.viewer(.showDisplay(id)))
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
