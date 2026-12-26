import SwiftUI

/// The picture's controls folded into one menu on iOS's bar: Fit · 100% and the stats, with the same events as the
/// controls themselves, what the window puts first, and whatever it adds after them, as Show Keys. Where the bar is one
/// column wide and has room for them, two round buttons stand before the menu: the display, while the Mac has more than
/// one (``DisplayButton``), and Watch and Control as one (``ModeButton``); on a narrower one they are in the menu; and
/// more than one column wide the bar has them itself (``ModeSegments``), so the menu leaves them out.
struct FoldedControls<Lead: View, More: View>: View {
  let state: ViewerChromeState
  /// Bumped when the person clicks the picture while watching: Control bounces once.
  let pulse: Int
  /// How the bar shows the display and Watch and Control.
  let modeSwitch: ModeSwitch
  let send: (MainEvent) -> Void
  /// What the menu holds before the controls.
  @ViewBuilder let lead: Lead
  /// What the menu holds after the controls.
  @ViewBuilder let more: More

  var body: some View {
    if modeSwitch == .button {
      if let shown = state.shownDisplayName {
        DisplayButton(state: state, shown: shown, look: .grouped, send: send)
      }
      ModeButton(state: state, pulse: pulse, send: send)
    }
    ViewMenu(title: state.controlsMenu, grouped: modeSwitch == .button) {
      lead
      ControlsMenuItems(state: state, modes: modeSwitch == .menu, displays: modeSwitch == .menu, send: send)
      more
    }
  }
}

#if DEBUG
  #Preview("With Watch and Control inside, beside one button, and beside the bar's own segments") {
    HStack(spacing: Spacing.l) {
      ForEach([ModeSwitch.menu, .button, .segments], id: \.self) { modeSwitch in
        HStack(spacing: ViewerLayout.barButtonGap) {
          FoldedControls(state: PreviewStates.controlling, pulse: 0, modeSwitch: modeSwitch) { _ in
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
