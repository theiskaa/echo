import SwiftUI

/// A ``FormRow`` that ends in the value it stands at and the system's stepper, which moves it a step at a time. The
/// value stays whole on one line, the title wrapping instead where the row is narrow; VoiceOver reads it in words for
/// the stepper.
struct StepperRow: View {
  let row: StepperRowState
  let set: (Int) -> Void

  var body: some View {
    FormRow(title: row.title) {
      HStack(spacing: Spacing.m) {
        Text(row.value)
          .font(Typography.rowValue)
          .monospacedDigit()
          .foregroundStyle(.secondary)
          .fixedSize()
          .accessibilityHidden(true)
        Stepper(row.title, value: step, in: .zero...max(row.steps - 1, .zero))
          .labelsHidden()
          .fixedSize()
          .accessibilityValue(row.spoken)
      }
    }
  }

  private var step: Binding<Int> {
    Binding(get: { row.step }, set: { set($0) })
  }
}

#if DEBUG
  #Preview("Key repeat, light and dark") {
    let keyboard = PreviewStates.mobileSettings.keyboard
    HStack(alignment: .top, spacing: 0) {
      ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
        FormGroup(look: .page) {
          StepperRow(row: keyboard.repeatDelay) { _ in }
          StepperRow(row: keyboard.repeatRate) { _ in }
        }
        .padding(SettingsLayout.columnInset)
        .frame(width: SettingsLayout.column)
        .background(Palette.page)
        .environment(\.colorScheme, scheme)
      }
    }
  }
#endif
