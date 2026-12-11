import SwiftUI

/// The Mac a visit is open to, first on the home on iOS, one button that shows the visit again: the picture's place,
/// which holds the Mac's icon, its name, where the visit stands, and Show as a blue sign. In a narrow card the visit's
/// line wraps before it is cut. Where text is at an accessibility size the three stand one under another.
struct OpenNowCard: View {
  let card: OpenNowState
  let show: () -> Void
  @Environment(\.dynamicTypeSize) private var textSize
  // The card's width, which says how large the picture's place is.
  @State private var width: CGFloat = 0

  var body: some View {
    Button(action: show) {
      layout {
        picture
        VStack(alignment: .leading, spacing: Typography.lineGap) {
          Text(card.name)
            .font(Typography.headline)
            .lineLimit(textSize.isAccessibilitySize ? 2 : 1)
          Text(card.line)
            .font(Typography.caption)
            .foregroundStyle(.secondary)
            .contentTransition(.opacity)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        Button(card.show) {}
          .buttonStyle(.capsule(.primary, .small))
          .allowsHitTesting(false)
      }
      .padding(.horizontal, HomeLayout.cardInset)
      .padding(.vertical, HomeLayout.cardRise)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .buttonStyle(PillRowStyle(outline: outline))
    .background(Palette.listCard, in: outline)
    .onGeometryChange(for: CGFloat.self) { proxy in
      proxy.size.width
    } action: { made in
      width = made
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(card.spoken)
    .accessibilityHint(card.hint)
    .accessibilityAddTraits(.isButton)
  }

  // The Mac's icon on a tile's grey, at the size of the picture of its screen.
  private var picture: some View {
    Image(systemName: card.symbol)
      .font(.system(size: HomeLayout.pictureIcon))
      .foregroundStyle(.secondary)
      .frame(width: size.width, height: size.height)
      .background(Palette.fill, in: RoundedRectangle(cornerRadius: MainLayout.screenRadius))
      .opacity(card.isDimmed ? HomeLayout.dimmed : 1)
      .accessibilityHidden(true)
  }

  private var size: CGSize {
    HomeLayout.picture(in: width)
  }

  private var outline: RoundedRectangle {
    RoundedRectangle(cornerRadius: Radius.group)
  }

  private var layout: AnyLayout {
    textSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s))
      : AnyLayout(HStackLayout(spacing: HomeLayout.gap))
  }
}

#if DEBUG
  #Preview("Watching and reconnecting, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.m) {
        OpenNowCard(card: PreviewStates.openNow("Watching · this network")) {}
        OpenNowCard(card: PreviewStates.openNow("Reconnecting", isDimmed: true)) {}
      }
      .padding()
      .frame(width: PreviewStates.phoneWidth)
      .background(Palette.listGround)
    }
  }
#endif
