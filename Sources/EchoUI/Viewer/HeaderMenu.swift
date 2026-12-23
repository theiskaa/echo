import SwiftUI

/// The menu the picture's controls fold into in the Mac's window where they don't all fit beside Watch · Control: the
/// displays, Fit and 100%, the stats and full screen, with the same events as the controls themselves. An ellipsis on
/// a round control, named as the menu bar's menu that holds them too.
struct HeaderMenu: View {
  let state: ViewerChromeState
  let send: (MainEvent) -> Void

  var body: some View {
    Menu {
      if state.shownDisplayName != nil {
        DisplayPicker(state: state, titled: true, send: send)
      }
      ForEach(ControlsMenuItems.scales(state), id: \.value) { item in
        Toggle(
          item.title,
          isOn: Binding(get: { state.shownScale == item.value }, set: { _ in send(.viewer(.scale(item.value))) })
        )
      }
      Divider()
      Button(state.statsItem) { send(.viewer(.toggleStats)) }
      Button(state.fullScreen) { send(.toggleFullScreen) }
    } label: {
      Image(systemName: "ellipsis")
        .font(.system(size: ViewerLayout.icon))
        .frame(width: ViewerLayout.control, height: ViewerLayout.control)
        .contentShape(Circle())
    }
    .menuStyle(.button)
    .menuIndicator(.hidden)
    .buttonStyle(.plain)
    .controlFace(in: .circle)
    .fixedSize()
    .help(state.controlsMenu)
    .accessibilityLabel(state.controlsMenu)
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      HeaderMenu(state: PreviewStates.controlling) { _ in }
        .padding()
    }
  }
#endif
