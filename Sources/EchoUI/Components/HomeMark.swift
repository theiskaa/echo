import SwiftUI

/// Echo's mark alone, large, at the leading side of the home's bar: the brand, where a title would only say the app's
/// name. It grows with the person's text size as far as the bar has room, so the bar never cuts it, and past that a
/// long press shows it larger. VoiceOver reads it as Echo's name, the home's heading.
struct HomeMark: View {
  /// "Echo".
  let name: String
  @ScaledMetric(relativeTo: HomeLayout.markGrowth) private var mark = HomeLayout.markSize

  var body: some View {
    EchoMark(active: true)
      // A colour, not the hierarchy's style, in which the bar over the iPad's list drew nothing of a canvas.
      .foregroundStyle(Palette.label)
      // The mark covers only part of the square it draws in: the square is as large as the mark asks, and the bar is
      // given the mark's own box, so it lines up by what shows.
      .frame(width: square, height: square)
      .frame(width: width, height: width * EchoMark.box.height / EchoMark.box.width)
      // The bar lays a leading item as narrow as it can be, which would shrink the mark.
      .fixedSize()
      .accessibilityElement()
      .accessibilityLabel(name)
      .accessibilityAddTraits(.isHeader)
      .accessibilityShowsLargeContentViewer {
        Label {
          Text(name)
        } icon: {
          EchoMark(active: true)
        }
      }
  }

  // As wide as the person's text size asks, up to as wide as it is when as tall as the bar has room for.
  private var width: CGFloat {
    min(mark, HomeLayout.markMost * EchoMark.box.width / EchoMark.box.height)
  }

  // The square the mark draws in, at that width.
  private var square: CGFloat {
    width * EchoMark.square / EchoMark.box.width
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      HomeMark(name: PreviewStates.homeOpen.title)
        .padding()
    }
  }
#endif
