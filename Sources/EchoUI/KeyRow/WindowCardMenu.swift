import SwiftUI

/// The menu beside the Close of the card of the Mac's windows: how they show, and whether the picture zooms to one.
struct WindowCardMenu: View {
  let state: WindowCardState
  /// How wide and tall its button is, as Close beside it.
  let side: CGFloat
  let send: (KeyRowEvent) -> Void

  var body: some View {
    Menu {
      Picker(state.menu, selection: Binding(get: { state.look }, set: { send(.windows(.look($0))) })) {
        ForEach(state.looks) { look in
          Label(look.name, systemImage: look.symbol)
            .tag(look.id)
        }
      }
      .pickerStyle(.inline)
      .labelsHidden()
      Toggle(state.zoom, isOn: Binding(get: { state.zooms }, set: { send(.windows(.zooms($0))) }))
    } label: {
      Label(state.menu, systemImage: Self.symbol)
        .labelStyle(.iconOnly)
        .font(Typography.rowCommandsTitle)
        .frame(width: side, height: side)
        .contentShape(Rectangle())
    }
    .menuOrder(.fixed)
    .buttonStyle(.plain)
    // The system draws a menu a little wider than its label.
    .frame(width: side, height: side)
  }

  private static let symbol = "ellipsis"
}

#if DEBUG
  #Preview("Open it") {
    WindowCardMenu(state: PreviewStates.windowCard, side: KeyRowLayout.key) { _ in }
      .padding()
  }
#endif
