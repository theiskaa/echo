import SwiftUI

/// The picture's controls as a menu's items: what is switched often first, in one row, Fit, 100% and the stats, each
/// lit while it is on; then, where asked, Watch · Control and the displays in a menu that says the one shown, with the
/// same events as the controls themselves. The folded controls' menu holds them, and the menu on the tools' rail
/// beside a sideways picture.
struct ControlsMenuItems: View {
  let state: ViewerChromeState
  /// Whether Watch and Control stand among them, as where no button beside the menu has them.
  let modes: Bool
  /// Whether the displays stand among them, as where no button beside the menu has them.
  let displays: Bool
  let send: (MainEvent) -> Void

  /// The symbol of the stats.
  static let statsSymbol = "waveform.path.ecg"
  /// The symbol of a display, on the display's menu.
  static let displaySymbol = "display"

  /// The symbol over Fit or 100% in the menu's row, a pair: arrows in, arrows out.
  ///
  /// - Parameter scale: Fit or 100%.
  /// - Returns: Its symbol.
  static func scaleSymbol(_ scale: ViewerScale) -> String {
    switch scale {
    case .fit: "arrow.down.right.and.arrow.up.left"
    case .actual: "arrow.up.left.and.arrow.down.right"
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
    ControlGroup {
      ForEach(Self.scales(state), id: \.value) { item in
        Toggle(
          item.title,
          systemImage: Self.scaleSymbol(item.value),
          isOn: Binding(get: { state.shownScale == item.value }, set: { _ in send(.viewer(.scale(item.value))) })
        )
      }
      Toggle(
        state.stats,
        systemImage: Self.statsSymbol,
        isOn: Binding(get: { state.showsStats }, set: { _ in send(.viewer(.toggleStats)) })
      )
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
    if displays, let shown = state.shownDisplayName {
      Menu {
        DisplayPicker(state: state, send: send)
      } label: {
        MenuValueLabel(title: state.displayMenu, value: shown, symbol: Self.displaySymbol)
      }
    }
  }
}

#if DEBUG
  #Preview("In the controls' menu, with Watch and Control and the displays, and without") {
    let state = PreviewStates.controlling
    HStack(spacing: Spacing.l) {
      Menu(state.controlsMenu) {
        ControlsMenuItems(state: state, modes: true, displays: true) { _ in }
      }
      Menu(state.controlsMenu) {
        ControlsMenuItems(state: state, modes: false, displays: false) { _ in }
      }
    }
    .padding()
  }
#endif
