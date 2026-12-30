import SwiftUI

/// The menu beside the Close of the card of the Mac's windows, a small circle as it is: how they show, and whether the
/// picture zooms to one.
struct WindowCardMenu: View {
  let state: WindowCardState
  let send: (KeyRowEvent) -> Void

  var body: some View {
    // Drawn apart from the menu, whose own label the system shows and hides at once as the card fades.
    Button {
    } label: {
      Image(systemName: Self.symbol)
        .font(Typography.small.weight(.semibold))
        .foregroundStyle(Colors.secondaryLabel)
    }
    .buttonStyle(.circle(.quiet, .small))
    .allowsHitTesting(false)
    .accessibilityHidden(true)
    .overlay { menu }
  }

  private var menu: some View {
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
      Color.clear
        .frame(width: ControlLayout.closeButton, height: ControlLayout.closeButton)
        .contentShape(Rectangle())
    }
    .menuOrder(.fixed)
    .buttonStyle(.plain)
    .accessibilityLabel(state.menu)
  }

  private static let symbol = "ellipsis"
}

#if DEBUG
  #Preview("Open it") {
    WindowCardMenu(state: PreviewStates.windowCard) { _ in }
      .padding()
  }
#endif
