import SwiftUI

/// A ``FormRow`` with the system's slider of steps under its title, its two ends named at its sides.
struct SliderRow: View {
  let row: SliderRowState
  let set: (Int) -> Void
  @Environment(\.formLook) private var look

  var body: some View {
    FormRow {
      VStack(alignment: .leading, spacing: Spacing.s) {
        Text(row.title)
          .font(Typography.name)
        Slider(value: step, in: .zero...Double(max(row.steps - 1, 1)), step: 1) {
          Text(row.title)
        } minimumValueLabel: {
          end(row.least)
        } maximumValueLabel: {
          end(row.most)
        }
        .accessibilityValue(row.value)
      }
    }
  }

  private var step: Binding<Double> {
    Binding(get: { Double(row.step) }, set: { set(Int($0.rounded())) })
  }

  private func end(_ words: String) -> some View {
    Text(words)
      .font(look.detail)
      .foregroundStyle(.secondary)
  }
}
