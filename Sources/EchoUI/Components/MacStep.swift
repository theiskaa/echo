import SwiftUI

/// One step on the Mac, in a card of them (``MacSteps``): its number in a quiet circle, where a row's icon
/// stands, then what to do, with the names of what to choose there in bold, and a
/// button that shares a link where the step has one. At the largest text sizes the number stands
/// over the words, so they have the row's whole width and no word breaks inside itself.
struct MacStep: View {
  let number: Int
  let text: AttributedString
  /// What a small round button at its end shares, by AirDrop or a message, to open on the Mac; nil for none.
  var link: URL?
  /// What VoiceOver reads for that button.
  var share = ""
  @Environment(\.formLook) private var look
  @Environment(\.dynamicTypeSize) private var textSize
  // How much the circle grows with text, as a row's icon does.
  @ScaledMetric(relativeTo: FormLook.tileGrowth) private var tileScale: CGFloat = 1

  var body: some View {
    HStack(alignment: textSize.isAccessibilitySize ? .top : .center, spacing: .zero) {
      words
      if let link {
        button(link)
      }
    }
    .padding(look.rowInset)
    .frame(minHeight: look.rowHeight)
  }

  private var words: some View {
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
    .accessibilityElement(children: .combine)
  }

  // Its circle ends where the row's words may, and it takes a finger past that, within the row.
  private func button(_ link: URL) -> some View {
    ShareLink(item: link) {
      Image(systemName: "square.and.arrow.up")
        .font(Typography.calloutTitle)
        .foregroundStyle(.tint)
        .frame(width: HomeLayout.cardMore, height: HomeLayout.cardMore)
        .background(Colors.fill, in: .circle)
        .dynamicTypeSize(...HomeLayout.lockupLargest)
        .frame(width: HomeLayout.info, height: HomeLayout.info)
        .contentShape(.rect)
    }
    .buttonStyle(.borderless)
    .padding(.vertical, -HomeLayout.leaveMargin)
    .padding(.trailing, -HomeLayout.leaveMargin)
    .accessibilityLabel(share)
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
        MacStep(number: 1, text: step, link: PreviewStates.homeEmpty.link, share: "Share")
          .frame(width: PreviewStates.phoneWidth)
          .background(Colors.listCard)
          .environment(\.formLook, .page)
      }
    }
  }
#endif
