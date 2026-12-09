import SwiftUI

/// The picture's controls folded into one menu, for a bar with no room for them beside the Mac's name: the display,
/// Watch or Control, Fit or 100% and the stats, each as ``HeaderControls`` has it, with the same events.
struct HeaderControlsMenu: View {
  let state: ViewerChromeState
  /// The menu's name, as its button is read.
  let title: String
  let send: (MainEvent) -> Void

  var body: some View {
    Menu {
      if state.shownDisplayName != nil {
        Picker(
          selection: Binding(get: { state.shownDisplay }, set: { send(.viewer(.showDisplay($0))) })
        ) {
          ForEach(Array(state.displays.enumerated()), id: \.offset) { index, name in
            Label(name, systemImage: "display")
              .tag(index)
          }
        } label: {
          EmptyView()
        }
        .pickerStyle(.inline)
      }
      Picker(
        selection: Binding(
          get: { state.chosen },
          set: { send(.viewer($0 == .watching ? .watch : .control)) }
        )
      ) {
        Label(state.watch, systemImage: "eye")
          .tag(ViewerMode.watching)
        Label(state.control, systemImage: "cursorarrow")
          .tag(ViewerMode.controlling)
      } label: {
        Text(state.modeLabel)
      }
      .pickerStyle(.inline)
      .disabled(!state.canControl)
      Picker(selection: Binding(get: { state.scale }, set: { send(.viewer(.scale($0))) })) {
        Text(state.fit)
          .tag(ViewerScale.fit)
        Text(state.actual)
          .tag(ViewerScale.actual)
      } label: {
        Text(state.scaleLabel)
      }
      .pickerStyle(.inline)
      Toggle(isOn: Binding(get: { state.showsStats }, set: { _ in send(.viewer(.toggleStats)) })) {
        Label(state.stats, systemImage: "waveform.path.ecg")
      }
    } label: {
      Label(title, systemImage: "ellipsis")
    }
    .accessibilityLabel(title)
  }
}

#if DEBUG
  #Preview("Folded") {
    HeaderControlsMenu(state: PreviewStates.controlling, title: "View") { _ in }
      .padding()
  }
#endif
