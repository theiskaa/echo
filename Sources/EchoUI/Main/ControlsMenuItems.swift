import SwiftUI

/// The picture's controls as a menu's items: the displays, Watch · Control where asked, Fit · 100% and the stats, with
/// the same events as the controls themselves. The folded controls' menu holds them, and the Mac's name on the rail
/// beside a sideways picture opens them.
struct ControlsMenuItems: View {
  let state: ViewerChromeState
  /// Whether Watch and Control stand among them, as where no button beside the menu switches them.
  let modes: Bool
  let send: (MainEvent) -> Void

  /// The symbol of the stats.
  static let statsSymbol = "waveform.path.ecg"

  /// Fit and 100%, as the capsule and the menu show them.
  ///
  /// - Parameter state: The controls.
  /// - Returns: The two.
  static func scales(_ state: ViewerChromeState) -> [SegmentedCapsule<ViewerScale>.Item] {
    [.init(value: .fit, title: state.fit), .init(value: .actual, title: state.actual)]
  }

  var body: some View {
    if let shown = state.shownDisplayName {
      DisplayPicker(state: state, shown: shown, send: send)
    }
    if modes {
      Picker(selection: Binding(get: { state.chosen }, set: { send(.viewer($0.event)) })) {
        ForEach(state.modes, id: \.value) { item in
          Label(item.title, systemImage: item.symbol ?? "")
            .tag(item.value)
        }
      } label: {
        Text(state.modeLabel)
      }
      .pickerStyle(.inline)
      .disabled(!state.canControl)
    }
    Picker(selection: Binding(get: { state.shownScale }, set: { $0.map { send(.viewer(.scale($0))) } })) {
      ForEach(Self.scales(state), id: \.value) { item in
        Text(item.title)
          .tag(Optional(item.value))
      }
    } label: {
      Text(state.scaleLabel)
    }
    .pickerStyle(.inline)
    Toggle(isOn: Binding(get: { state.showsStats }, set: { _ in send(.viewer(.toggleStats)) })) {
      Label(state.stats, systemImage: Self.statsSymbol)
    }
  }
}
