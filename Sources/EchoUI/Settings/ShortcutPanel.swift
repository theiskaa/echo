import SwiftUI

/// The control shortcut on Keyboard in the Mac's Settings: its keys as large as real ones, and under them what it does
/// with Change…, and Use and the shortcut Echo starts with once another is chosen. While it waits for a new one, the
/// keys say what to type, lit, the line under its name says what it takes or why the last one was refused, and the
/// button cancels. Two rows of one group, which draws the line between them.
struct ShortcutPanel: View {
  let state: ShortcutCardState
  let send: (SettingsEvent) -> Void

  var body: some View {
    ShortcutKeys(keys: state.keys, isLit: state.isRecording, label: state.spoken, look: .grand)
      .frame(maxWidth: .infinity)
      .padding(.vertical, SettingsLayout.grandKeysRoom)
    FormRow(title: state.title, detail: state.detail) {
      HStack(spacing: Spacing.s) {
        if let reset = state.reset {
          Button(reset) { send(.resetShortcut) }
            .buttonStyle(.capsule(.quiet, .small))
        }
        Button(state.change) { send(.recordShortcut) }
          .buttonStyle(.capsule(.quiet, .small))
          .accessibilityLabel(state.changeLabel)
      }
      .fixedSize()
    }
  }
}

#if DEBUG
  #Preview("⌘Esc, recording after a refusal, and another, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.l) {
        ForEach(
          [PreviewStates.settingsKeyboard, PreviewStates.settingsRecording, PreviewStates.settingsOwnShortcut],
          id: \.shortcut.spoken
        ) { page in
          FormGroup(look: .settings, rowsLead: .nothing) {
            ShortcutPanel(state: page.shortcut) { _ in }
          }
        }
      }
      .sampleSettings()
    }
  }
#endif
