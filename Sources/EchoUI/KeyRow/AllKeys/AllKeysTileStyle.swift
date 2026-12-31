import SwiftUI

/// A key in the list of every key as a button: its face on a cap (``AllKeysCap``) and its name, the button's label,
/// under it; beside it at the accessibility text sizes, where a name needs a line's whole width.
struct AllKeysTileStyle: ButtonStyle {
  let face: KeyRowFace
  @Environment(\.dynamicTypeSize) private var typeSize

  func makeBody(configuration: Configuration) -> some View {
    let beside = typeSize.isAccessibilitySize
    let layout =
      beside
      ? AnyLayout(HStackLayout(spacing: FormLook.rowGap))
      : AnyLayout(VStackLayout(spacing: AllKeysLayout.nameGap))
    layout {
      AllKeysCap(face: face, pressed: configuration.isPressed)
        .dynamicTypeSize(...KeyRowLayout.largestText)
        .accessibilityHidden(true)
      configuration.label
        .font(Typography.keyName)
        .lineLimit(beside ? nil : 2)
        .multilineTextAlignment(beside ? .leading : .center)
    }
    .foregroundStyle(Colors.label)
    .frame(maxWidth: .infinity, alignment: beside ? .leading : .center)
    .contentShape(Rectangle())
  }
}

#if DEBUG
  #Preview("A symbol, a word, and at the largest text") {
    VStack(spacing: Spacing.l) {
      ForEach([DynamicTypeSize.large, .accessibility3], id: \.self) { size in
        HStack {
          ForEach([KeyRowKey.home, .function(5)], id: \.self) { key in
            let cap = PreviewStates.keyRowCap(key)
            Button(cap.name) {}
              .buttonStyle(AllKeysTileStyle(face: cap.face))
          }
        }
        .dynamicTypeSize(size)
      }
    }
    .padding()
  }
#endif
