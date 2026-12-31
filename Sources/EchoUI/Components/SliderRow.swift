import SwiftUI

/// A ``FormRow`` whose control is the system's slider after the row's title, and takes the room the title leaves:
/// between a tortoise and a hare, as iOS's own Tracking Speed is, or a small letter and a large one, as its Text Size
/// is. It moves a step at a time. VoiceOver reads the title and the step, in words, for the slider.
struct SliderRow: View {
  let row: SliderRowState
  let set: (Int) -> Void

  var body: some View {
    FormRow(title: row.title) {
      HStack(spacing: FormLook.rowGap) {
        end(symbols.low)
        Slider(value: step, in: .zero...Double(max(row.steps - 1, 1)), step: 1) {
          Text(row.title)
        }
        .accessibilityValue(row.spoken)
        end(symbols.high)
      }
    }
    .spokenByControl()
  }

  private var step: Binding<Double> {
    Binding(get: { Double(row.step) }, set: { set(Int($0.rounded())) })
  }

  private var symbols: (low: String, high: String) {
    switch row.ends {
    case .speed: ("tortoise", "hare")
    case .textSize: ("textformat.size.smaller", "textformat.size.larger")
    }
  }

  private func end(_ symbol: String) -> some View {
    Image(systemName: symbol)
      .font(Typography.rowValue)
      .foregroundStyle(Colors.secondaryLabel)
      .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("Speed and Text Size, light and dark") {
    LightAndDark(alignment: .top) {
      FormGroup(look: .sheet) {
        SliderRow(row: PreviewStates.mobileSettings.touch.trackingSpeed) { _ in }
        SliderRow(row: PreviewStates.mobileSettings.keyboard.talk.size) { _ in }
      }
      .sampleColumn(on: Colors.page)
    }
  }
#endif
