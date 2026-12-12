import SwiftUI

/// A row of a ``FormGroup`` that is the system's slider between a tortoise and a hare, as iOS's own Tracking Speed is,
/// which moves a step at a time. VoiceOver reads its step in words.
struct SliderRow: View {
  let row: SliderRowState
  let set: (Int) -> Void
  @Environment(\.formLook) private var look

  var body: some View {
    HStack(spacing: FormLook.rowGap) {
      end("tortoise")
      Slider(value: step, in: .zero...Double(max(row.steps - 1, 1)), step: 1) {
        Text(row.title)
      }
      .accessibilityValue(row.spoken)
      end("hare")
    }
    .padding(look.rowInset)
    .frame(minHeight: look.rowHeight)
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
