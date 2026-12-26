import SwiftUI

/// Keyboard: Start in Control in a group of its own, the control shortcut as large keys with Change…, which records
/// another, then what the keys do while controlling, as two cards side by side, each a small drawing over its switch:
/// the one that sends system shortcuts across, with what it waits for under it, and Zoom to Type. The page moves in one
/// soft step as the shortcut's row grows and shrinks, and as what system shortcuts wait for comes and goes.
struct KeyboardPage: View {
  let state: KeyboardPageState
  let send: (SettingsEvent) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: SettingsLayout.groupGap) {
      FormGroup(look: .settings, rowsLead: .nothing) {
        SwitchRow(row: state.startInControl) { send(.startInControl($0)) }
      }
      FormGroup(title: state.shortcutTitle, look: .settings, rowsLead: .nothing) {
        ShortcutPanel(state: state.shortcut, send: send)
      }
      FormGroup(title: state.title, look: .settings, holdsCards: true) {
        HStack(alignment: .top, spacing: SettingsLayout.cardGap) {
          SwitchCard(row: state.systemShortcuts, problem: state.systemShortcutsProblem, send: send) {
            send(.systemShortcuts($0))
          } drawing: {
            SystemShortcutsDrawing(shortcuts: state.systemShortcutKeys)
          }
          SwitchCard(row: state.zoomToType, send: send) {
            send(.zoomToType($0))
          } drawing: {
            ZoomToTypeDrawing(word: state.zoomSample)
          }
        }
        .fixedSize(horizontal: false, vertical: true)
      }
    }
    .pageMotion(state)
  }
}

#if DEBUG
  #Preview("⌘Esc, light and dark") {
    LightAndDark(alignment: .top) {
      KeyboardPage(state: PreviewStates.settingsKeyboard) { _ in }
        .sampleSettings()
    }
  }

  #Preview("Accessibility off") {
    KeyboardPage(state: PreviewStates.settingsShortcutsOff) { _ in }
      .sampleSettings()
  }
#endif
