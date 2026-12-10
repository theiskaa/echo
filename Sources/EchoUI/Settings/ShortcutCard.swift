import SwiftUI

/// The control shortcut, centred on a panel: its keys, what it does, and Change Shortcut…, with Use and the shortcut
/// the device starts with beside it once another is chosen. While it waits for a new one, the keys say what to type,
/// lit, the line under them says what it takes or why the last one was refused, and the button cancels. The changes
/// come in one soft step. Where the next key typed is taken by a view, rather than seen before every view as on a Mac,
/// that view, the recorder, sits behind the card, drawing nothing.
struct ShortcutCard<Recorder: View>: View {
  let state: ShortcutCardState
  let send: (SettingsEvent) -> Void
  let recorder: Recorder

  /// Creates the card.
  ///
  /// - Parameters:
  ///   - state: What it draws.
  ///   - send: Receives what the person does.
  ///   - recorder: The view that takes the next key typed while it waits.
  init(state: ShortcutCardState, send: @escaping (SettingsEvent) -> Void, @ViewBuilder recorder: () -> Recorder) {
    self.state = state
    self.send = send
    self.recorder = recorder()
  }

  var body: some View {
    VStack(spacing: SettingsLayout.keysGap) {
      ShortcutKeys(keys: state.keys, isLit: state.isRecording, label: state.spoken)
      Text(state.title)
        .font(Typography.name)
      if let detail = state.detail {
        Text(detail)
          .font(Typography.cardDetail)
          .foregroundStyle(.secondary)
          .multilineTextAlignment(.center)
          .fixedSize(horizontal: false, vertical: true)
      }
      HStack(spacing: Spacing.s) {
        if let reset = state.reset {
          Button(reset) { send(.resetShortcut) }
            .buttonStyle(.capsule(.quiet, .small))
        }
        Button(state.change) { send(.recordShortcut) }
          .buttonStyle(.capsule(.quiet, .small))
      }
    }
    .frame(maxWidth: .infinity)
    .padding(SettingsLayout.keysInset)
    .background {
      recorder
    }
    .panelGround()
    .animation(Motion.strong(Motion.crossFade), value: state)
  }
}

extension ShortcutCard where Recorder == EmptyView {
  /// Creates the card where the next key typed is seen before every view, so no view takes it.
  ///
  /// - Parameters:
  ///   - state: What it draws.
  ///   - send: Receives what the person does.
  init(state: ShortcutCardState, send: @escaping (SettingsEvent) -> Void) {
    self.init(state: state, send: send) {
      EmptyView()
    }
  }
}

#if DEBUG
  #Preview("⌘Esc, recording, and another") {
    VStack(spacing: Spacing.l) {
      ShortcutCard(state: PreviewStates.settingsKeyboard.shortcut) { _ in }
      ShortcutCard(state: PreviewStates.settingsRecording.shortcut) { _ in }
      ShortcutCard(state: PreviewStates.settingsOwnShortcut.shortcut) { _ in }
    }
    .padding()
    .frame(width: SettingsLayout.column)
    .background(Palette.card)
  }
#endif
