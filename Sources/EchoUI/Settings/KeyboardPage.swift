import SwiftUI

/// Keyboard: the control shortcut drawn as keys on a panel of its own, with Change Shortcut…, which records another,
/// the switch that sends system shortcuts across while controlling, and Zoom to Type in a group of its own, as iOS's
/// Keyboard has it.
struct KeyboardPage: View {
  let state: KeyboardPageState
  let send: (SettingsEvent) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: SettingsLayout.partGap) {
      ShortcutCard(state: state.shortcut, send: send)
      FormGroup(title: state.title, footnote: state.footnote, look: .card) {
        SwitchRow(row: state.systemShortcuts) { send(.systemShortcuts($0)) }
      }
      if let zoomToType = state.zoomToType {
        FormGroup(look: .card) {
          SwitchRow(row: zoomToType) { send(.zoomToType($0)) }
        }
      }
    }
  }
}

#if DEBUG
  #Preview("⌘Esc") {
    KeyboardPage(state: PreviewStates.settingsKeyboard) { _ in }
      .padding(SettingsLayout.columnInset)
      .frame(width: SettingsLayout.column)
      .background(Palette.settingsPane)
  }

  #Preview("Recording after a refusal, and another shortcut, dark") {
    VStack(spacing: Spacing.xxl) {
      KeyboardPage(state: PreviewStates.settingsRecording) { _ in }
      KeyboardPage(state: PreviewStates.settingsOwnShortcut) { _ in }
    }
    .padding(SettingsLayout.columnInset)
    .frame(width: SettingsLayout.column)
    .background(Palette.settingsPane)
    .preferredColorScheme(.dark)
  }
#endif
