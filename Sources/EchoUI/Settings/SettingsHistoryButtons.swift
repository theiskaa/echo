import SwiftUI

/// Back and forward before the section's name, in one capsule as System Settings' toolbar has them, each lit under the
/// pointer as the sidebar toggle is, and pale while there is nowhere to go.
struct SettingsHistoryButtons: View {
  let state: SettingsHistoryState
  let send: (SettingsEvent) -> Void

  var body: some View {
    HStack(spacing: 0) {
      button("chevron.left", state.back, enabled: state.canGoBack, event: .back)
      button("chevron.right", state.forward, enabled: state.canGoForward, event: .forward)
    }
    .padding(.horizontal, Spacing.xxs)
    .background {
      Capsule()
        .fill(Palette.historyFace)
        .overlay {
          Capsule()
            .strokeBorder(Palette.toggleStroke, lineWidth: ControlLayout.hairline)
        }
        .elevation(.selection)
    }
  }

  private func button(_ symbol: String, _ name: String, enabled: Bool, event: SettingsEvent) -> some View {
    Button {
      send(event)
    } label: {
      Image(systemName: symbol)
        .fontWeight(.semibold)
    }
    .buttonStyle(GlyphButtonStyle())
    .opacity(enabled ? 1 : ControlLayout.disabled)
    .disabled(!enabled)
    .help(name)
    .accessibilityLabel(name)
  }
}

#if DEBUG
  #Preview("Back only, and both, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.m) {
        SettingsHistoryButtons(state: PreviewStates.settingsHome.history) { _ in }
        SettingsHistoryButtons(state: PreviewStates.settingsSearched.history) { _ in }
      }
      .padding(Spacing.l)
      .background(Palette.settingsPane)
    }
  }
#endif
