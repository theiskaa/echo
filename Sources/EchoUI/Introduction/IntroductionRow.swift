import SwiftUI

/// A row of an introduction page's list: a tile, a title, what it says under it, and whatever stands at its end. Words
/// that change fade in their place, and so does the tile. Where text is at an accessibility size what stands at the end
/// goes under the words if the two don't fit side by side.
struct IntroductionRow<End: View>: View {
  let symbol: String
  let tile: IntroductionTile.Look
  let title: String
  let detail: String?
  let dot: Color?
  let isDimmed: Bool
  let look: IntroductionRowLook
  let end: End
  @Environment(\.dynamicTypeSize) private var textSize
  @ScaledMetric(relativeTo: FormLook.tileGrowth) private var tileScale: CGFloat = 1

  /// Creates the row.
  ///
  /// - Parameters:
  ///   - symbol: The SF Symbol on its tile.
  ///   - tile: What the tile is drawn as.
  ///   - title: Its title.
  ///   - detail: What it says under it, if anything.
  ///   - dot: The dot before that, if any.
  ///   - isDimmed: Whether it is quieter, as one whose turn hasn't come.
  ///   - look: How large it is.
  ///   - end: What stands at its end: a button, or how it stands.
  init(
    symbol: String,
    tile: IntroductionTile.Look = .plain,
    title: String,
    detail: String? = nil,
    dot: Color? = nil,
    isDimmed: Bool = false,
    look: IntroductionRowLook = .regular,
    @ViewBuilder end: () -> End
  ) {
    self.symbol = symbol
    self.tile = tile
    self.title = title
    self.detail = detail
    self.dot = dot
    self.isDimmed = isDimmed
    self.look = look
    self.end = end()
  }

  var body: some View {
    row
      .padding(IntroductionLayout.rowInset)
      .frame(maxWidth: .infinity, minHeight: look.height, alignment: .leading)
      // Offered less than its words need, as in a stack of a fixed height, it would close up on them.
      .fixedSize(horizontal: false, vertical: true)
      .coordinateSpace(.named(IntroductionPlace.space))
  }

  @ViewBuilder private var row: some View {
    if ControlLayout.controlMayGoUnder(at: textSize) {
      BesideOrUnderLayout(gap: IntroductionLayout.rowGap, spacing: IntroductionLayout.rowGap) {
        lead
        end
      }
    } else {
      HStack(spacing: IntroductionLayout.rowGap) {
        lead
        end
      }
    }
  }

  private var lead: some View {
    HStack(spacing: IntroductionLayout.rowGap) {
      IntroductionTile(symbol: symbol, look: tile, isDimmed: isDimmed, side: look.tile * tileScale)
        .modifier(IntroductionPlace())
      VStack(alignment: .leading, spacing: IntroductionLayout.rowDetailGap) {
        FadingWords(title, alignment: .leading)
          .font(look.title)
          .foregroundStyle(isDimmed ? Colors.secondaryLabel : Colors.label)
          // A detail that takes one row more moves it up in a row that has the room, and one that takes one less down,
          // onto the last one's words.
          .modifier(IntroductionPlace(comes: Motion.introductionSwapIn))
        if let detail {
          said(detail)
            .transition(Motion.introductionSwap)
        }
      }
      .multilineTextAlignment(.leading)
      .animation(Motion.introductionFade, value: isDimmed)
    }
    .accessibilityElement(children: .combine)
  }

  private func said(_ detail: String) -> some View {
    ZStack(alignment: .leading) {
      StateLine(detail: detail, dot: dot)
        .fixedSize(horizontal: false, vertical: true)
        .id(detail)
        // The same words with a dot before them start further in: they fade there too, and never move.
        .id(dot == nil)
        .transition(Motion.introductionSwap)
    }
    .font(Typography.introductionDetail)
    .foregroundStyle(Colors.secondaryLabel)
    .animation(Motion.introductionFade, value: detail)
    .animation(Motion.introductionFade, value: dot)
  }
}

extension IntroductionRow where End == EmptyView {
  /// Creates a row with nothing at its end.
  init(
    symbol: String,
    tile: IntroductionTile.Look = .plain,
    title: String,
    detail: String? = nil,
    dot: Color? = nil,
    isDimmed: Bool = false,
    look: IntroductionRowLook = .regular
  ) {
    self.init(symbol: symbol, tile: tile, title: title, detail: detail, dot: dot, isDimmed: isDimmed, look: look) {
      EmptyView()
    }
  }
}

#if DEBUG
  #Preview("One done, one to do and one whose turn hasn't come, and two Macs, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        IntroductionList {
          ForEach(Array(PreviewStates.introductionCards.enumerated()), id: \.offset) { place, words in
            IntroductionRow(
              symbol: "accessibility",
              tile: place == 0 ? .done : .plain,
              title: words.title,
              detail: words.detail
            )
          }
          IntroductionRow(symbol: "eye", title: PreviewStates.introductionPair, isDimmed: true)
        }
        IntroductionList {
          ForEach(PreviewStates.introductionNearby) { mac in
            IntroductionRow(
              symbol: mac.symbol,
              title: mac.name,
              detail: mac.detail,
              dot: Colors.live,
              look: .compact
            ) {
              Button(PreviewStates.introductionPair) {}
                .buttonStyle(.capsule)
            }
          }
        }
      }
      .frame(width: PreviewStates.phoneWidth)
      .padding()
      .background(Colors.page)
    }
  }
#endif
