import SwiftUI

/// The mark beside a visit's state while the device saves: its symbol at the state's own text size, so it grows with
/// it, quiet for a saving the person chose and orange for heat. A button of its own, which opens the card that says
/// what is saved and turns it off; it takes a touch as wide and as tall as the bar's controls do, past its own edges,
/// so nothing beside it moves. VoiceOver reads "Saving energy", valued by the reason.
struct SavingMark: View {
  let state: SavingMarkState
  let open: () -> Void

  var body: some View {
    Button(action: open) {
      Image(systemName: state.symbol)
        .font(Typography.small)
        .foregroundStyle(state.tone.color)
        .frame(minHeight: ViewerLayout.control)
        .contentShape(ControlTouch.mark)
    }
    .buttonStyle(.plain)
    .accessibilityLabel(state.label)
    .accessibilityValue(state.value)
    .accessibilityHint(state.hint)
  }
}

#if DEBUG
  #Preview("A leaf, and a thermometer at both heats, light and dark") {
    HStack(spacing: 0) {
      ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
        HStack(spacing: Spacing.l) {
          ForEach(PreviewStates.savingMarks, id: \.name) { sample in
            SavingMark(state: sample.state) {}
          }
        }
        .padding(Spacing.l)
        .background(Palette.page)
        .environment(\.colorScheme, scheme)
      }
    }
  }
#endif
