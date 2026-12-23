import SwiftUI

/// One step on the Mac, in a card of them (``MacSteps``): its number in a quiet circle, where a row's icon
/// stands, then what to do, with the names of what to choose there in bold. At the largest text sizes the number stands
/// over the words, so they have the row's whole width and no word breaks inside itself.
struct MacStep: View {
  let number: Int
  let text: AttributedString
  /// Whether it is as tall as it is given, rather than as its words.
  var fills = false
  @Environment(\.formLook) private var look
  @Environment(\.dynamicTypeSize) private var textSize
  // How much the circle grows with text, as a row's icon does.
  @ScaledMetric(relativeTo: FormLook.tileGrowth) private var tileScale: CGFloat = 1

  var body: some View {
    layout {
      Text(number, format: .number)
        .font(Typography.headline)
        .frame(width: IconLayout.icon * tileScale, height: IconLayout.icon * tileScale)
        .background(Colors.fill, in: Circle())
      Text(text)
        .font(look.name)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    .padding(look.rowInset)
    .frame(minHeight: look.rowHeight, maxHeight: fills ? .infinity : nil)
    .accessibilityElement(children: .combine)
  }

  private var layout: AnyLayout {
    textSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s))
      : AnyLayout(HStackLayout(spacing: FormLook.rowGap))
  }
}

#if DEBUG
  #Preview("The first step, light and dark") {
    LightAndDark {
      if let step = PreviewStates.homeEmpty.steps.first {
        MacStep(number: 1, text: step)
          .frame(width: PreviewStates.phoneWidth)
          .background(Colors.listCard)
          .environment(\.formLook, .page)
      }
    }
  }
#endif
