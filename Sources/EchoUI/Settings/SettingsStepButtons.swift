import SwiftUI

/// The previous and next section's buttons before the section's name, in one capsule as System Settings' toolbar has
/// them, each lit under the pointer as the sidebar toggle is, and pale at the first or last section.
struct SettingsStepButtons: View {
  let state: SettingsStepState
  let send: (SettingsEvent) -> Void

  var body: some View {
    HStack(spacing: 0) {
      button("chevron.left", state.previous, enabled: state.hasPrevious, event: .previous)
      button("chevron.right", state.next, enabled: state.hasNext, event: .next)
    }
    .padding(.horizontal, Spacing.xxs)
    .background {
      Capsule()
        .fill(Palette.stepFace)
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
  #Preview("At the first section, and between two, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.m) {
        SettingsStepButtons(state: PreviewStates.settingsHome.steps) { _ in }
        SettingsStepButtons(state: PreviewStates.settings(.picture).steps) { _ in }
      }
      .padding(Spacing.l)
      .background(Palette.settingsPane)
    }
  }
#endif
