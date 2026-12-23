import SwiftUI

/// What may not fit its room on an introduction page: it scrolls then, and fades out toward an edge that more of it
/// lies past, over no more than what lies there, so what it starts and ends with is whole once it is reached. The
/// system's own effect at a scroll's edge isn't used, as it draws only under a bar over what scrolls, and a page has
/// none.
struct IntroductionScroll<Content: View>: View {
  @ViewBuilder let content: Content
  @State private var fades = Fades()

  var body: some View {
    ScrollView {
      content
        .padding([.top, .horizontal], IntroductionLayout.scrollSlack)
        .coordinateSpace(.named(IntroductionPlace.space))
    }
    .scrollBounceBehavior(.basedOnSize)
    .onScrollGeometryChange(for: Fades.self) { scroll in
      Fades(scroll)
    } action: { _, new in
      fades = new
    }
    .animation(Motion.introductionFade) { scroll in
      scroll.fadingEdges(top: fades.top, foot: fades.foot)
    }
    // A focus ring round what stands at the edges isn't cut.
    .padding([.top, .horizontal], -IntroductionLayout.scrollSlack)
  }

  // How tall the fade at each edge is.
  private struct Fades: Equatable {
    var top: CGFloat = 0
    var foot: CGFloat = 0

    init() {}

    init(_ scroll: ScrollGeometry) {
      let shown = scroll.visibleRect
      top = Self.fade(over: shown.minY - IntroductionLayout.scrollSlack)
      foot = Self.fade(over: scroll.contentSize.height - shown.maxY)
    }

    private static func fade(over past: CGFloat) -> CGFloat {
      min(max(0, past), IntroductionLayout.scrollFade)
    }
  }
}

#if DEBUG
  #Preview("Scroll it, light and dark") {
    LightAndDark {
      IntroductionScroll {
        IntroductionList {
          ForEach(PreviewStates.introductionNearby + [PreviewStates.introductionOpening]) { mac in
            IntroductionRow(symbol: mac.symbol, title: mac.name, detail: mac.detail)
          }
        }
      }
      .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth / 2)
      .padding()
      .background(Colors.page)
    }
  }
#endif
