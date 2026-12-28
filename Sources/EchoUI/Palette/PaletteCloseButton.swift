import SwiftUI

/// The command palette's round close button, beside its field where the room is narrow, as tall as the field.
struct PaletteCloseButton: View {
  /// What VoiceOver calls it.
  let title: String
  let close: () -> Void
  @ScaledMetric(relativeTo: .body) private var side = PaletteLayout.row

  var body: some View {
    Button(action: close) {
      Image(systemName: Self.symbol)
        .font(Typography.barGlyph)
        .foregroundStyle(Colors.secondaryLabel)
        .frame(width: side, height: side)
        .background(Colors.fill, in: Circle())
        .contentShape(ControlTouch.circle)
        .modifier(PointerLight(outline: .circle))
    }
    .buttonStyle(.plain)
    .accessibilityLabel(title)
  }

  private static let symbol = "xmark"
}

#if DEBUG
  #Preview("Beside the field") {
    LightAndDark {
      PaletteCloseButton(title: PreviewStates.palette.close) {}
        .padding()
    }
  }
#endif
