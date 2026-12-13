import SwiftUI

/// A ``FormRow`` that is the system's slider between a tortoise and a hare, as iOS's own Tracking Speed is, after the
/// row's tile where it has a symbol, which moves a step at a time. VoiceOver reads its step in words.
struct SliderRow: View {
  let row: SliderRowState
  let set: (Int) -> Void

  var body: some View {
    FormRow(symbol: row.symbol) {
      HStack(spacing: FormLook.rowGap) {
        end("tortoise")
        Slider(value: step, in: .zero...Double(max(row.steps - 1, 1)), step: 1) {
          Text(row.title)
        }
        .accessibilityValue(row.spoken)
        end("hare")
      }
    }
  }

  private var step: Binding<Double> {
    Binding(get: { Double(row.step) }, set: { set(Int($0.rounded())) })
  }

  private func end(_ symbol: String) -> some View {
    Image(systemName: symbol)
      .font(Typography.rowValue)
      .foregroundStyle(.secondary)
      .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("Tracking Speed, light and dark") {
    LightAndDark(alignment: .top) {
      FormGroup(look: .sheet) {
        SliderRow(row: PreviewStates.mobileSettings.touch.trackingSpeed) { _ in }
      }
      .padding(SettingsLayout.columnInset)
      .frame(width: SettingsLayout.column)
      .background(Palette.page)
    }
  }
#endif
