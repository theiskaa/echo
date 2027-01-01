import SwiftUI

/// The Mac a visit is open to, first on the home on iOS, one button that shows the visit again: the picture's place,
/// with a small sign on its corner that a tap shows the visit large, but beside the visit itself, its name, and where
/// the visit stands. What leaves the Mac stands over it, at the end of its heading (``HomeSection``). The picture's
/// place holds a small still of the visit's picture, which the front end gives, over the Mac's icon, which shows until
/// there is a still and while the card says none shows; its size comes from the card's width alone. In a narrow card
/// the visit's line keeps to its first half (``HomeLine``). Where text is at an accessibility size the three stand one
/// under another.
struct OpenNowCard<Live: View>: View {
  let card: OpenNowState
  /// What it is drawn on.
  var ground = Colors.listCard
  /// The still of the visit's picture, which draws nothing while there is none.
  let live: Live
  let show: () -> Void
  @Environment(\.dynamicTypeSize) private var textSize
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // The card's width, which says how large the picture's place is.
  @State private var width: CGFloat = 0

  var body: some View {
    HomeRowButton(outline: outline, tap: show) {
      layout {
        picture
        VStack(alignment: .leading, spacing: Typography.lineGap) {
          Text(card.name)
            .font(Typography.headline)
            .lineLimit(textSize.isAccessibilitySize ? nil : 2)
            .fixedSize(horizontal: false, vertical: textSize.isAccessibilitySize)
          HomeLine(line: card.line, status: card.status, dot: card.dot.color)
            .font(Typography.caption)
            .foregroundStyle(Colors.secondaryLabel)
            .contentTransition(.opacity)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .padding(.horizontal, HomeLayout.cardInset)
      .padding(.vertical, HomeLayout.cardRise)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .background(ground, in: outline)
    // Where the visit stands changes in place, as watching giving way to reconnecting.
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: card)
    .onGeometryChange(for: CGFloat.self) { proxy in
      proxy.size.width
    } action: { made in
      width = made
    }
    .accessibilityLabel(card.spoken)
    .accessibilityHint(card.hint)
  }

  // The Mac's icon on a tile's grey, at the size of the picture of its screen, under the still of that picture.
  private var picture: some View {
    DeviceSymbol(name: card.symbol)
      .font(.system(size: HomeLayout.pictureIcon))
      .foregroundStyle(Colors.secondaryLabel)
      .frame(width: size.width, height: size.height)
      .background(Colors.fill, in: screen)
      .overlay {
        live
          .clipShape(screen)
          .opacity(card.showsPicture ? 1 : 0)
      }
      // Faded as one, so the icon never shows through a dimmed still.
      .compositingGroup()
      .opacity(card.isDimmed ? HomeLayout.dimmed : 1)
      .overlay(alignment: .bottomTrailing) {
        if card.expands {
          sign
            .transition(.opacity)
        }
      }
      .accessibilityHidden(true)
  }

  private var sign: some View {
    Image(systemName: "arrow.up.left.and.arrow.down.right")
      .font(Typography.pictureSign)
      .foregroundStyle(Colors.overlayText)
      .frame(width: HomeLayout.pictureSign, height: HomeLayout.pictureSign)
      .background(Colors.overlay, in: .circle)
      .padding(HomeLayout.pictureSignInset)
  }

  private var screen: RoundedRectangle {
    RoundedRectangle(cornerRadius: MainLayout.screenRadius)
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
  #Preview("Watching, reconnecting, locked and beside the visit, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.m) {
        OpenNowCard(card: PreviewStates.openNow("Watching · this network"), live: PreviewStates.wallpaper) {
        }
        OpenNowCard(
          card: PreviewStates.openNow("Reconnecting…", dot: .waiting, isDimmed: true),
          live: PreviewStates.wallpaper
        ) {
        }
        OpenNowCard(
          card: PreviewStates.openNow("Locked", dot: .waiting, showsPicture: false),
          live: PreviewStates.wallpaper
        ) {
        }
        OpenNowCard(
          card: PreviewStates.openNow("Watching · this network", expands: false, leave: nil),
          live: PreviewStates.wallpaper
        ) {
        }
      }
      .padding()
      .frame(width: PreviewStates.phoneWidth)
      .background(Colors.listGround)
    }
  }
#endif
