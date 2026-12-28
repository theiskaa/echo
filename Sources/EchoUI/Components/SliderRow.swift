import SwiftUI

/// A ``FormRow`` whose control is the system's slider between a tortoise and a hare, as iOS's own Tracking Speed is,
/// after the row's title, and takes the room the title leaves. It moves a step at a time. VoiceOver reads the title
/// and the step, in words, for the slider.
struct SliderRow: View {
  let row: SliderRowState
  let set: (Int) -> Void

  var body: some View {
    FormRow(title: row.title) {
      HStack(spacing: FormLook.rowGap) {
        end("tortoise")
        Slider(value: step, in: .zero...Double(max(row.steps - 1, 1)), step: 1) {
          Text(row.title)
        }
        .accessibilityValue(row.spoken)
        end("hare")
      }
    }
    .spokenByControl()
  }

  private var step: Binding<Double> {
    Binding(get: { Double(row.step) }, set: { set(Int($0.rounded())) })
  }

  private func end(_ symbol: String) -> some View {
    Image(systemName: symbol)
      .font(Typography.rowValue)
      .foregroundStyle(Colors.secondaryLabel)
      .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("Speed, light and dark") {
    LightAndDark(alignment: .top) {
      FormGroup(look: .sheet) {
        SliderRow(row: PreviewStates.mobileSettings.touch.trackingSpeed) { _ in }
      }
      .sampleColumn(on: Colors.page)
    }
  }
#endif
