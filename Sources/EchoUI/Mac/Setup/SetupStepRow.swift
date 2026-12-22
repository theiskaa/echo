import SwiftUI

/// A permission still to allow, at Setup's top: its symbol on the accent, what it is for, and the buttons that move it
/// on, the one thing to do now filled with the accent and pressed by Return.
struct SetupStepRow: View {
  let step: SetupStepState
  let send: (SettingsEvent) -> Void
  @Environment(\.formLook) private var look

  var body: some View {
    HStack(spacing: look.tileGap) {
      Tile(
        symbol: step.symbol,
        side: look.deviceTile,
        iconSize: look.deviceTile * FormLook.deviceSymbolShare,
        background: .accentColor,
        foreground: Colors.onAccent
      )
      VStack(alignment: .leading, spacing: look.detailGap) {
        Text(step.title)
          .font(Typography.headline)
        Text(step.detail)
          .font(look.detail)
          .foregroundStyle(.secondary)
      }
      .fixedSize(horizontal: false, vertical: true)
      Spacer(minLength: look.tileGap)
      buttons
    }
    .padding(SettingsLayout.stepInset)
    .accessibilityElement(children: .contain)
  }

  private var buttons: some View {
    HStack(spacing: Spacing.s) {
      if let progress = step.progress {
        WorkingStatus(text: progress)
      }
      ForEach(step.others, id: \.title) { other in
        Button(other.title) { send(other.event) }
          .buttonStyle(.capsule(.plain, .large))
      }
      if let main = step.main {
        Button(main.title) { send(main.event) }
          .buttonStyle(.capsule(.primary, .large))
          .keyboardShortcut(.defaultAction)
      }
    }
  }
}

#if DEBUG
  #Preview("Each state, light and dark") {
    LightAndDark(alignment: .top) {
      FormGroup(look: .card, rowsLead: .device, ground: Colors.accentSoft) {
        ForEach(PreviewStates.setupSteps) { step in
          SetupStepRow(step: step) { _ in }
        }
      }
      .padding(Spacing.xxl)
      .frame(width: SettingsLayout.setupWidth)
      .background(Colors.window)
    }
  }
#endif
