import SwiftUI

/// A key at the command palette's foot, as Rex draws its hints: what it does, then the key in an outlined cap.
struct PaletteHintView: View {
  let hint: PaletteHint

  var body: some View {
    HStack(spacing: Spacing.xs) {
      Text(hint.word)
      Text(hint.keys)
        .font(Typography.keyCap)
        .padding(.horizontal, ControlLayout.keyCapPadding)
        .frame(minWidth: ControlLayout.keyCap, minHeight: ControlLayout.keyCap)
        .overlay {
          RoundedRectangle(cornerRadius: ControlLayout.keyCapRadius, style: .continuous)
            .strokeBorder(Palette.paletteKeyRim)
        }
    }
    .accessibilityElement(children: .combine)
  }
}

#if DEBUG
  #Preview("Run and Close") {
    HStack {
      ForEach(PreviewStates.palette.hints, id: \.self) { hint in
        PaletteHintView(hint: hint)
      }
    }
    .padding()
  }
#endif
