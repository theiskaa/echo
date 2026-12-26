import SwiftUI

/// The Mac a visit is open to, first on the home on iOS, one button that shows the visit again: the picture's place,
/// its name, where the visit stands, and Show as a blue sign, but beside the visit itself; and
/// at its end a small grey button of its own that leaves the Mac, there too not beside the visit. The picture's place
/// holds a small still of the visit's picture, which the front end gives, over the Mac's icon, which shows until there
/// is a still and while the card says none shows; its size comes from the card's width alone. In a narrow card the
/// visit's line keeps to its first half (``HomeLine``). Where text is at an accessibility size the three stand one
/// under another.
struct OpenNowCard<Live: View>: View {
  let card: OpenNowState
  /// What it is drawn on.
  var ground = Colors.listCard
  /// The still of the visit's picture, which draws nothing while there is none.
  let live: Live
  let show: () -> Void
  /// Leaves the Mac.
  let leave: () -> Void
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
            .lineLimit(2)
          HomeLine(line: card.line, status: card.status, dot: card.lineDot?.color)
            .font(Typography.caption)
            .foregroundStyle(Colors.secondaryLabel)
            .contentTransition(.opacity)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        if let show = card.show {
          Button(show) {}
            .buttonStyle(.capsule(.primary, .small))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .transition(.opacity)
        }
      }
      .padding(.leading, HomeLayout.cardInset)
      .padding(.trailing, leavesRoom)
      .padding(.vertical, HomeLayout.cardRise)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .overlay(alignment: textSize.isAccessibilitySize ? .topTrailing : .trailing) {
      if let words = card.leave {
        Button(action: leave) {
          Image(systemName: "xmark")
            .font(Typography.calloutTitle)
            .foregroundStyle(Colors.secondaryLabel)
            .frame(width: HomeLayout.cardMore, height: HomeLayout.cardMore)
            .background(Colors.fill, in: .circle)
            .dynamicTypeSize(...HomeLayout.lockupLargest)
            .frame(width: HomeLayout.info, height: HomeLayout.info)
            .contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .padding(.trailing, HomeLayout.leaveInset)
        // Level with the picture's top where the words stand under it.
        .padding(.top, textSize.isAccessibilitySize ? HomeLayout.cardRise - HomeLayout.leaveMargin : .zero)
        .accessibilityLabel(words)
        .transition(.opacity)
      }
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
    Image(systemName: card.symbol)
      .font(.system(size: HomeLayout.pictureIcon))
      .foregroundStyle(.secondary)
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
      .accessibilityHidden(true)
  }

  // From the row's end to what it holds: past the button that leaves the Mac, beside it, but where the words stand
  // under the picture and that button at the picture's side.
  private var leavesRoom: CGFloat {
    guard card.leave != nil, !textSize.isAccessibilitySize else {
      return HomeLayout.cardInset
    }
    return HomeLayout.leaveInset + HomeLayout.info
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
        } leave: {
        }
        OpenNowCard(
          card: PreviewStates.openNow("Reconnecting", dot: .waiting, isDimmed: true),
          live: PreviewStates.wallpaper
        ) {
        } leave: {
        }
        OpenNowCard(
          card: PreviewStates.openNow("Locked", dot: .waiting, showsPicture: false),
          live: PreviewStates.wallpaper
        ) {
        } leave: {
        }
        OpenNowCard(
          card: PreviewStates.openNow("Watching · this network", show: nil, leave: nil),
          live: PreviewStates.wallpaper
        ) {
        } leave: {
        }
      }
      .padding()
      .frame(width: PreviewStates.phoneWidth)
      .background(Colors.listGround)
    }
  }
#endif
