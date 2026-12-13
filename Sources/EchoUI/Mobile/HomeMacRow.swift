import SwiftUI

/// A Mac's row on the home on iOS: one button, a tap on which opens the Mac, tries it again, pairs it or shows its
/// page, the same at any width; its icon on a tile, faded for a Mac away, its name, and where it stands in one line
/// that keeps to its first half where the row is narrow (``HomeLine``). At its end a paired Mac has the info button, a
/// button of its own that shows the Mac's page; a Mac found nearby has "Pair" in blue, a sign, not a second button; and
/// a Mac being opened a spinner. Beside the page it is drawn chosen while its page shows. Where text is at an
/// accessibility size the words stand under the tile, the tile grows with the text, and the word for pairing goes under
/// them where the two don't fit side by side.
struct HomeMacRow: View {
  let mac: HomeMacState
  /// Whether it is the row chosen, its page beside the list.
  let isChosen: Bool
  /// The corner of what lights under it as it is pressed or chosen.
  let corner: CGFloat
  let tap: () -> Void
  /// Shows the Mac's page, from the info button.
  let info: () -> Void
  @Environment(\.dynamicTypeSize) private var textSize
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @ScaledMetric(relativeTo: FormLook.tileGrowth) private var tileScale: CGFloat = 1
  @ScaledMetric(relativeTo: .title2) private var infoSide = HomeLayout.info

  var body: some View {
    Button(action: tap) {
      HStack(spacing: HomeLayout.gap) {
        if mac.action.hasInfo {
          lead
          Spacer(minLength: 0)
          // The info button's room; the button stands over it, a button of its own.
          Color.clear
            .frame(width: infoSide, height: infoSide)
        } else if ControlLayout.controlMayGoUnder(at: textSize) {
          BesideOrUnderLayout(gap: HomeLayout.gap, spacing: Spacing.s) {
            lead
            end
          }
        } else {
          lead
          Spacer(minLength: 0)
          end
        }
      }
      .padding(.leading, HomeLayout.cardInset)
      .padding(.trailing, mac.action.hasInfo ? HomeLayout.infoInset : HomeLayout.cardInset)
      .padding(.vertical, Spacing.s)
      .frame(maxWidth: .infinity, minHeight: HomeLayout.row, alignment: .leading)
    }
    .buttonStyle(PillRowStyle(isSelected: isChosen, outline: RoundedRectangle(cornerRadius: corner)))
    .overlay(alignment: .trailing) {
      if mac.action.hasInfo {
        Button(action: info) {
          Image(systemName: "info.circle")
            .font(Typography.rowInfo)
            .frame(width: infoSide, height: infoSide)
            .contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .padding(.trailing, HomeLayout.infoInset)
        .accessibilityLabel(mac.info)
      }
    }
    .animation(reduceMotion ? Motion.reduced : Motion.strong(Motion.crossFade), value: mac)
    .accessibilityLabel(mac.spoken)
    .accessibilityHint(mac.hint)
    .accessibilityAddTraits(isChosen ? .isSelected : [])
  }

  private var words: some View {
    VStack(alignment: .leading, spacing: Typography.lineGap) {
      Text(mac.name)
        .font(isChosen ? Typography.headline : Typography.name)
        // A long name wraps between its words before it is cut.
        .lineLimit(2)
      HomeLine(line: mac.line, status: mac.status, dot: mac.dot?.color)
        .font(Typography.caption)
        .foregroundStyle(.secondary)
        .contentTransition(.opacity)
    }
    .multilineTextAlignment(.leading)
  }

  // The tile and the words: side by side, or, where text is at an accessibility size, the words under the tile at the
  // row's whole width, so no word of them breaks.
  private var lead: some View {
    leadLayout {
      Tile(
        symbol: mac.symbol,
        side: HomeLayout.tile * tileScale,
        iconSize: HomeLayout.tileIcon * tileScale,
        shape: .square,
        corner: HomeLayout.tileCorner,
        foreground: mac.isDimmed ? Palette.resting : .primary
      )
      words
    }
  }

  private var leadLayout: AnyLayout {
    textSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s))
      : AnyLayout(HStackLayout(spacing: HomeLayout.gap))
  }

  // The end of a row with no info button: the word for pairing, or a spinner.
  @ViewBuilder private var end: some View {
    switch mac.action {
    case .pair(let word, _):
      Text(word)
        .font(Typography.body)
        .foregroundStyle(.tint)
        .accessibilityHidden(true)
        .transition(.opacity)
    case .busy:
      ProgressView()
        .transition(.opacity)
    case .open, .page:
      EmptyView()
    }
  }
}

#if DEBUG
  #Preview("Ready, away, found nearby, being opened and chosen, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.xxs) {
        ForEach(PreviewStates.homeMacs + [PreviewStates.homeFoundNearby]) { mac in
          HomeMacRow(mac: mac, isChosen: false, corner: HomeLayout.pressCorner(oneColumn: true), tap: {}, info: {})
        }
        HomeMacRow(
          mac: PreviewStates.homeConnecting,
          isChosen: false,
          corner: HomeLayout.pressCorner(oneColumn: true),
          tap: {},
          info: {}
        )
        HomeMacRow(mac: PreviewStates.homeStudio, isChosen: true, corner: HomeLayout.rowCorner, tap: {}, info: {})
      }
      .frame(width: PreviewStates.phoneWidth)
      .background(Palette.listCard)
    }
  }
#endif
