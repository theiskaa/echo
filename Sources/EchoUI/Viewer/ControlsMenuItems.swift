import SwiftUI

/// The picture's controls as a menu's items, each beside its symbol: the displays, in a menu named for the one shown,
/// Watch · Control where asked, Fit · 100% and the stats, with the same events as the controls themselves. The folded
/// controls' menu holds them, and the Mac's name on the rail beside a sideways picture opens them.
struct ControlsMenuItems: View {
  let state: ViewerChromeState
  /// Whether Watch and Control stand among them, as where no button beside the menu switches them.
  let modes: Bool
  let send: (MainEvent) -> Void

  /// The symbol of the stats.
  static let statsSymbol = "waveform.path.ecg"
  /// The symbol of a display, on the display's menu.
  static let displaySymbol = "display"

  /// The symbol beside Fit or 100%, as the command palette shows them, so every item in the menu has one and their
  /// names stand on one edge.
  ///
  /// - Parameter scale: Fit or 100%.
  /// - Returns: Its symbol.
  static func scaleSymbol(_ scale: ViewerScale) -> String {
    switch scale {
    case .fit: "arrow.down.right.and.arrow.up.left"
    case .actual: "1.magnifyingglass"
    }
  }

  /// Fit and 100%, as the capsule and the menu show them.
  ///
  /// - Parameter state: The controls.
  /// - Returns: The two.
  static func scales(_ state: ViewerChromeState) -> [SegmentedCapsule<ViewerScale>.Item] {
    [.init(value: .fit, title: state.fit), .init(value: .actual, title: state.actual)]
  }

  var body: some View {
    // The displays in a menu of their own named for the one shown, so a long name stays on one line and every item here
    // stands beside a symbol, the names on one edge.
    if let shown = state.shownDisplayName {
      Menu {
        DisplayPicker(state: state, shown: shown, send: send)
      } label: {
        Label(shown, systemImage: Self.displaySymbol)
      }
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
        Label(item.title, systemImage: Self.scaleSymbol(item.value))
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

#if DEBUG
  #Preview("In the controls' menu, with Watch and Control and without") {
    let state = PreviewStates.controlling
    HStack(spacing: Spacing.l) {
      Menu(state.controlsMenu) {
        ControlsMenuItems(state: state, modes: true) { _ in }
      }
      Menu(state.controlsMenu) {
        ControlsMenuItems(state: state, modes: false) { _ in }
      }
    }
    .padding()
  }
#endif
