import SwiftUI

/// The mark beside a visit's state while the device saves: its symbol at the state's own text size, so it grows with
/// it, quiet for a saving the person chose and orange for heat. A button of its own, which opens the card that says
/// what is saved; it takes a touch about as wide and as tall as the bar's controls do, past its own edges, so nothing
/// beside it moves. VoiceOver reads "Saving energy", valued by the reason.
struct SavingMark: View {
  let state: SavingMarkState
  /// How far a tap reaches past it in a line of words, where it is as tall as they are; nil where it is as tall as the
  /// bar's controls.
  var reach: EdgeInsets?
  let open: () -> Void

  var body: some View {
    Button(action: open) {
      Image(systemName: state.symbol)
        .font(reach == nil ? Typography.small : Typography.soundMark)
        .foregroundStyle(state.tone.color)
        .frame(minHeight: reach == nil ? ViewerLayout.control : nil)
        .padding(reach ?? EdgeInsets())
        .contentShape(reach == nil ? AnyShape(ControlTouch.mark) : AnyShape(Rectangle()))
        .padding(reach?.negated ?? EdgeInsets())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(state.label)
    .accessibilityValue(state.value)
    .accessibilityHint(state.hint)
  }
}

#if DEBUG
  #Preview("A leaf, and a thermometer at both heats, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        ForEach(PreviewStates.savingMarks, id: \.name) { sample in
          SavingMark(state: sample.state) {}
        }
      }
      .sampleOver(Colors.page)
    }
  }
#endif
