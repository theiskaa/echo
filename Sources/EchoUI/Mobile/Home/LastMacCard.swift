import SwiftUI

/// The card of the Mac opened last, first on the home on iOS while no visit is open: the Mac's icon on a large tile,
/// faded while it is away, its name and where it stands, a quiet button at its top trailing corner that opens the Mac's
/// menu, and one large button, Watch, that opens it, the home's one blue button. Where the Mac didn't answer, or isn't
/// sharing, the card says what to check on it, a line each, and the button is Try Again; the one gives way to the other
/// in place, the card's top staying where it is. The button is as wide as the card in a narrow card and as wide as its
/// words in a wide one. Where text is at an accessibility size the words stand under the tile.
struct LastMacCard<Actions: View>: View {
  let card: LastMacState
  /// The Mac's menu: Rename…, Details and Forget.
  @ViewBuilder let menu: () -> Actions
  let send: (MainEvent) -> Void
  @Environment(\.dynamicTypeSize) private var textSize
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @ScaledMetric(relativeTo: .title2) private var tileScale: CGFloat = 1
  // The card's width, which says whether the button fills it.
  @State private var width: CGFloat = 0

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.l) {
      HStack(alignment: .top, spacing: HomeLayout.gap) {
        top
        Spacer(minLength: 0)
        Menu(content: menu) {
          Image(systemName: "ellipsis")
            .font(Typography.headline)
            // The colour itself, as a menu's label draws the primary style in its tint.
            .foregroundStyle(Color.primary)
            .frame(width: HomeLayout.cardMore, height: HomeLayout.cardMore)
            .background(Colors.fill, in: .circle)
            .contentShape(.circle)
        }
        .accessibilityLabel(card.more)
      }
      if let trouble = card.trouble {
        checks(trouble)
          .transition(.opacity)
      }
      Button {
        send(card.action.event(for: card.id))
      } label: {
        buttonLabel
      }
      .buttonStyle(.capsule(.primary, .page, fills: HomeLayout.watchFills(in: width) || textSize.isAccessibilitySize))
    }
    .padding(.horizontal, HomeLayout.cardInset)
    .padding(.vertical, HomeLayout.cardPadding)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(Colors.listCard, in: RoundedRectangle(cornerRadius: HomeLayout.cardCorner))
    // Watch giving way to Try Again and what to check, and back, in place: the card's top stays, and it grows or
    // shrinks at its foot.
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: card)
    .onGeometryChange(for: CGFloat.self) { proxy in
      proxy.size.width
    } action: { made in
      width = made
    }
  }

  // Watch or Try Again with its symbol; where text is at an accessibility size and the card is too narrow for both, as
  // in the sidebar, the words alone on one line, smaller as they must be, never broken inside a word.
  @ViewBuilder private var buttonLabel: some View {
    let label = Label(card.button, systemImage: card.buttonSymbol)
    if textSize.isAccessibilitySize {
      ViewThatFits(in: .horizontal) {
        label
        Text(card.button)
          .lineLimit(1)
          .minimumScaleFactor(HomeLayout.buttonLeastScale)
      }
    } else {
      label
    }
  }

  // The tile and the words: side by side, or, where text is at an accessibility size, the words under the tile.
  private var top: some View {
    layout {
      Tile(
        symbol: card.summary.symbol,
        side: HomeLayout.cardTile * tileScale,
        iconSize: HomeLayout.cardTileIcon * tileScale,
        shape: .square,
        corner: HomeLayout.cardTileCorner,
        foreground: card.summary.isDimmed ? Colors.resting : .primary
      )
      VStack(alignment: .leading, spacing: Typography.lineGap) {
        Text(card.summary.name)
          .font(Typography.cardName)
          .lineLimit(2)
        HomeLine(line: card.summary.line, status: card.summary.status, dot: card.summary.dot?.color)
          .font(Typography.small)
          .foregroundStyle(.secondary)
          .contentTransition(.opacity)
      }
      .multilineTextAlignment(.leading)
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel(card.summary.spoken)
  }

  // Why the Mac may not have answered, then what to check on it, a line each, with a thin line between them.
  private func checks(_ trouble: HomeTroubleState) -> some View {
    VStack(alignment: .leading, spacing: Spacing.s) {
      Text(trouble.intro)
        .font(Typography.small)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
      VStack(alignment: .leading, spacing: 0) {
        ForEach(trouble.checks) { check in
          Label(check.text, systemImage: check.symbol)
            .font(Typography.small)
            .padding(.vertical, Spacing.s)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .top) {
              if check.id != trouble.checks.first?.id {
                Divider()
              }
            }
        }
      }
    }
  }

  private var layout: AnyLayout {
    textSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s))
      : AnyLayout(HStackLayout(spacing: HomeLayout.gap))
  }
}

#if DEBUG
  #Preview("Ready and didn't answer, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.m) {
        LastMacCard(card: PreviewStates.lastStudio) {
          Button("Rename…") {}
        } send: { _ in
        }
        LastMacCard(card: PreviewStates.lastUnanswered) {
          Button("Rename…") {}
        } send: { _ in
        }
      }
      .padding()
      .frame(width: PreviewStates.phoneWidth)
      .background(Colors.listGround)
    }
  }
#endif
