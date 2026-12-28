import SwiftUI

/// The card of the Mac opened last, first on the home on iOS while no visit is open: the Mac's icon on a large tile,
/// faded while it is away, its name and where it stands, a quiet button at its top trailing corner that opens the Mac's
/// menu, and one large button, Watch, that opens it, the home's one blue button, grey beside a visit that has something
/// to answer. At Watch's side a small grey one opens it and takes control; where text is at an accessibility size that
/// is a button of its own under Watch, whose words need the width. Where every Mac opens controlled the large one says
/// Control instead, alone. Where the Mac didn't answer, or isn't sharing, the
/// card says what to check on it, a line each, and the button is Try Again; the one gives way to the other in place,
/// the card's top staying where it is. Beside the page of the visit being opened it has neither button and only says
/// where the visit stands. The button is as wide as the card in a narrow card and as wide as its words in a wide one.
/// Where text is at an accessibility size the words stand under the tile.
struct LastMacCard<Actions: View>: View {
  let card: LastMacState
  /// What it is drawn on.
  var ground = Colors.listCard
  /// The Mac's menu: Rename…, Details and Forget.
  @ViewBuilder let menu: () -> Actions
  let send: (MobileEvent) -> Void
  @Environment(\.dynamicTypeSize) private var textSize
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @ScaledMetric(relativeTo: .title2) private var tileScale: CGFloat = 1
  // The column of the symbols of what to check, which grows as they do.
  @ScaledMetric(relativeTo: .subheadline) private var checkSymbol = HomeLayout.checkSymbol
  // The card's width, which says whether the button fills it.
  @State private var width: CGFloat = 0

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.l) {
      HStack(alignment: .top, spacing: HomeLayout.gap) {
        top
        Spacer(minLength: 0)
        if !card.isQuiet {
          more
            .transition(.opacity)
        }
      }
      if let trouble = card.trouble {
        words(trouble)
          .transition(.opacity)
      }
      if !card.isQuiet {
        HStack(spacing: Spacing.s) {
          button
          if showsControl, let control = card.control {
            ControlCircle(name: control) { send(.openControlling(card.id)) }
              .transition(.opacity)
          }
        }
        .transition(.opacity)
        if textSize.isAccessibilitySize, let control = card.control {
          ControlButton(name: control) { send(.openControlling(card.id)) }
            .transition(.opacity)
        }
      }
    }
    .padding(.horizontal, HomeLayout.cardInset)
    .padding(.vertical, HomeLayout.cardPadding)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(ground, in: RoundedRectangle(cornerRadius: HomeLayout.cardCorner))
    // Watch giving way to Try Again and what to check, and back, in place: the card's top stays, and it grows or
    // shrinks at its foot.
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: card)
    .onGeometryChange(for: CGFloat.self) { proxy in
      proxy.size.width
    } action: { made in
      width = made
    }
  }

  // The button at the card's top corner that opens the Mac's menu.
  private var more: some View {
    Menu(content: menu) {
      Image(systemName: "ellipsis")
        .font(Typography.headline)
        // The colour itself, as a menu's label draws the primary style in its tint.
        .foregroundStyle(Color.primary)
        .frame(width: HomeLayout.cardMore, height: HomeLayout.cardMore)
        .background(Colors.fill, in: .circle)
        // As large as its circle holds, so it takes no room from the Mac's name.
        .dynamicTypeSize(...HomeLayout.lockupLargest)
        // Reached a touch's width across, though laid out at the size it draws.
        .padding(ViewerLayout.controlTouchRoom)
        .contentShape(.circle)
    }
    .padding(-ViewerLayout.controlTouchRoom)
    .accessibilityLabel(card.more)
  }

  // Watch or Try Again.
  private var button: some View {
    Button {
      send(.main(card.action.event(for: card.id)))
    } label: {
      buttonLabel
    }
    .buttonStyle(
      CapsuleButtonStyle(kind: card.isPrimary ? .primary : .secondary, size: .page, outline: outline)
    )
    // The card moves it as one: its new words would come in where it ends up, outside it until it is there.
    .geometryGroup()
  }

  // The button fills a narrow card, giving the one beside it its room.
  private var outline: CapsuleButtonStyle.Outline {
    let fills = HomeLayout.watchFills(in: width) || textSize.isAccessibilitySize
    return fills && showsControl ? .shared : .pill(fills: fills)
  }

  private var showsControl: Bool {
    card.control != nil && !textSize.isAccessibilitySize
  }

  // The button's words with their symbol; where text is at an accessibility size and the card is too narrow for both,
  // as in the sidebar, the words alone on one line, smaller as they must be, never broken inside a word.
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
          .foregroundStyle(Colors.secondaryLabel)
          .contentTransition(.opacity)
      }
      .multilineTextAlignment(.leading)
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel(card.summary.spoken)
  }

  // What to check on the Mac, or the one thing to do there.
  @ViewBuilder private func words(_ trouble: HomeTroubleState) -> some View {
    switch trouble {
    case .check(let heading, let checks):
      self.checks(checks, under: heading)
    case .tell(let words):
      Text(words)
        .font(Typography.small)
        .foregroundStyle(Colors.secondaryLabel)
        .fixedSize(horizontal: false, vertical: true)
    }
  }

  // What to check, a line each: the symbols in one column, however wide each is, the words on one edge, and the thin
  // lines between them from that edge to the card's side, as in the list under it.
  private func checks(_ checks: [HomeCheckState], under heading: String) -> some View {
    VStack(alignment: .leading, spacing: Spacing.s) {
      Text(heading)
        .font(Typography.callout)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityAddTraits(.isHeader)
      VStack(alignment: .leading, spacing: .zero) {
        ForEach(checks) { check in
          HStack(spacing: HomeLayout.gap) {
            Image(systemName: check.symbol)
              .foregroundStyle(Colors.secondaryLabel)
              .frame(width: checkSymbol)
              .accessibilityHidden(true)
            Text(check.text)
              .fixedSize(horizontal: false, vertical: true)
              .padding(.vertical, Spacing.s)
              .frame(maxWidth: .infinity, minHeight: HomeLayout.checkRow, alignment: .leading)
              .overlay(alignment: .top) {
                if check.id != checks.first?.id {
                  Divider()
                    .padding(.trailing, -HomeLayout.cardInset)
                }
              }
          }
          .font(Typography.small)
        }
      }
    }
    .padding(.leading, Spacing.xs)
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
