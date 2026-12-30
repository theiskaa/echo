import SwiftUI

/// The picture's controls folded into one menu on iOS's bar: Fit · 100% and the stats, with the same events as the
/// controls themselves, what the window puts first, and whatever it adds after them, as Show Keys, one column wide
/// under the Mac's whole name, which the bar may cut there; the name heads those, as the system draws no heading over
/// the row of controls the menu starts with. One column wide the menu has the displays, so the name keeps its room in
/// the bar; Watch and Control stand before it as one round button (``ModeButton``), or in it on a bar too narrow for
/// that. More than one column wide the bar has them itself (``DisplayButton``, ``ModeSegments``), so the menu leaves
/// them out, but for the displays where the windows' button has their place (``WindowsButton``).
struct FoldedControls<Lead: View, More: View>: View {
  let state: ViewerChromeState
  /// The Mac's name.
  let name: String
  /// Bumped when the person clicks the picture while watching: Control bounces once.
  let pulse: Int
  /// How the bar shows the display and Watch and Control.
  let modeSwitch: ModeSwitch
  /// Whether the menu has the displays, as where the bar has no button of them.
  let displays: Bool
  let send: (MainEvent) -> Void
  /// What the menu holds before the controls.
  @ViewBuilder let lead: Lead
  /// What the menu holds after the controls.
  @ViewBuilder let more: More

  var body: some View {
    if modeSwitch == .button {
      ModeButton(state: state, pulse: pulse, send: send)
    }
    ViewMenu(title: state.controlsMenu, grouped: modeSwitch == .button) {
      lead
      ControlsMenuItems(state: state, modes: modeSwitch == .menu, displays: displays, send: send)
      if modeSwitch.displaysInMenu {
        Section(name) { more }
      } else {
        more
      }
    }
    // The system draws a menu a little wider than its label: held to the cell of the buttons beside it.
    .frame(width: modeSwitch == .button ? ViewerLayout.barButton : nil)
  }
}

#if DEBUG
  #Preview("With Watch and Control inside, beside one button, and beside the bar's own segments") {
    HStack(spacing: Spacing.l) {
      ForEach([ModeSwitch.menu, .button, .segments], id: \.self) { modeSwitch in
        HStack(spacing: ViewerLayout.barButtonGap) {
          FoldedControls(
            state: PreviewStates.controlling,
            name: PreviewStates.headerOnStage.name,
            pulse: 0,
            modeSwitch: modeSwitch,
            displays: modeSwitch.displaysInMenu
          ) { _ in
          } lead: {
            PaletteMenuItem(title: PreviewStates.palette.title) {}
          } more: {
            Button(PreviewStates.showKeys) {}
          }
        }
      }
    }
    .padding()
  }
#endif
