import SwiftUI

/// A ``FormRow`` that ends in the value it stands at and the system's stepper, which moves it a step at a time. The
/// value stays whole on one line, the title wrapping instead where the row is narrow; where the two may go under the
/// title (``ControlLayout/controlMayGoUnder(at:)``), the value is smaller where the row is narrower than them.
/// VoiceOver reads the value in words for the stepper.
struct StepperRow: View {
  let row: StepperRowState
  let set: (Int) -> Void
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    FormRow(title: row.title) {
      HStack(spacing: Spacing.m) {
        Text(row.value)
          .font(Typography.rowValue)
          .monospacedDigit()
          .foregroundStyle(.secondary)
          .lineLimit(shrinks ? 1 : nil)
          .minimumScaleFactor(shrinks ? Typography.oneLineLeastScale : 1)
          .fixedSize(horizontal: !shrinks, vertical: true)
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

  private var shrinks: Bool {
    ControlLayout.controlMayGoUnder(at: textSize)
  }
}

#if DEBUG
  #Preview("Key repeat, light and dark") {
    let keyboard = PreviewStates.mobileSettings.keyboard
    HStack(alignment: .top, spacing: 0) {
      ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
        FormGroup(look: .sheet) {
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
