import SwiftUI

/// Echo's mark and name, small, at the leading side of the home's bar: the brand kept quiet, where a large title would
/// only say the app's name. Both grow with the person's text size.
struct HomeMark: View {
  /// "Echo".
  let name: String
  @ScaledMetric(relativeTo: HomeLayout.nameGrowth) private var mark = HomeLayout.markSize

  var body: some View {
    HStack(spacing: HomeLayout.markGap) {
      EchoMark(active: true)
        // A colour, not the hierarchy's style, in which the bar over the iPad's list drew nothing of a canvas.
        .foregroundStyle(Palette.label)
        .frame(width: mark, height: mark)
        .accessibilityHidden(true)
      Text(name)
        .font(Typography.homeName)
        .lineLimit(1)
    }
    .foregroundStyle(.primary)
    // The bar lays a leading item as narrow as it can be, which would cut the name.
    .fixedSize()
    .accessibilityElement(children: .combine)
    .accessibilityAddTraits(.isHeader)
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
