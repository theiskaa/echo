import SwiftUI

/// A Mac's row on the home on iOS, one button: its icon on a tile, its name, where it stands in one line, and at its
/// end what a tap does while the window is one column wide: a grey pill with a word, a chevron, or a spinner. The pill
/// is a sign, not a second button. With room for the list and the page a tap chooses the row, nothing stands at its
/// end, and it is drawn chosen while its page shows. Where text is at an accessibility size, what stands at the end
/// goes under the tile and the words where the two don't fit side by side, and the tile grows with the text.
struct HomeMacRow: View {
  let mac: HomeMacState
  /// What a tap does, shown at the row's end; nil where a tap chooses the row.
  let action: HomeRowAction?
  /// Whether it is the row chosen, its page beside the list.
  let isChosen: Bool
  /// The corner of what lights under it as it is pressed or chosen.
  let corner: CGFloat
  let tap: () -> Void
  @Environment(\.dynamicTypeSize) private var textSize
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @ScaledMetric(relativeTo: FormLook.tileGrowth) private var tileScale: CGFloat = 1

  var body: some View {
    Button(action: tap) {
      HStack(spacing: HomeLayout.gap) {
        if ControlLayout.controlMayGoUnder(at: textSize) {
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
      .padding(.horizontal, HomeLayout.cardInset)
      .padding(.vertical, Spacing.s)
      .frame(maxWidth: .infinity, minHeight: HomeLayout.row, alignment: .leading)
    }
    .buttonStyle(PillRowStyle(isSelected: isChosen, outline: RoundedRectangle(cornerRadius: corner)))
    .animation(reduceMotion ? Motion.reduced : Motion.strong(Motion.crossFade), value: mac)
    .animation(reduceMotion ? Motion.reduced : Motion.strong(Motion.crossFade), value: action)
    .accessibilityLabel(mac.spoken)
    .accessibilityHint(action == nil ? "" : mac.hint)
    .accessibilityAddTraits(isChosen ? .isSelected : [])
  }

  private var words: some View {
    VStack(alignment: .leading, spacing: Typography.lineGap) {
      Text(mac.name)
        .font(isChosen ? Typography.headline : Typography.name)
        .foregroundStyle(mac.isDimmed ? .secondary : .primary)
        .lineLimit(textSize.isAccessibilitySize ? 2 : 1)
      StateLine(detail: mac.line, dot: mac.dot?.color, dotTransition: AnyTransition(.scale.combined(with: .opacity)))
        .font(Typography.caption)
        .foregroundStyle(mac.isDimmed ? .tertiary : .secondary)
        .contentTransition(.opacity)
        .lineLimit(textSize.isAccessibilitySize ? nil : 1)
    }
    .multilineTextAlignment(.leading)
  }

  // The tile and the words beside it.
  private var lead: some View {
    HStack(spacing: HomeLayout.gap) {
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

  @ViewBuilder private var end: some View {
    switch action {
    case .open(let word):
      Button(word) {}
        .buttonStyle(.capsule(.quiet, .small))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .transition(.opacity)
    case .page:
      Image(systemName: "chevron.right")
        .font(Typography.chevron)
        .foregroundStyle(.tertiary)
        .transition(.opacity)
    case .busy:
      ProgressView()
        .transition(.opacity)
    case nil:
      EmptyView()
    }
  }
}

#if DEBUG
  #Preview("Sharing, out of reach, being opened and chosen, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.xxs) {
        ForEach(PreviewStates.homeMacs) { mac in
          HomeMacRow(mac: mac, action: mac.action, isChosen: false, corner: 0) {}
        }
        HomeMacRow(mac: PreviewStates.homeConnecting, action: .busy, isChosen: false, corner: 0) {}
        HomeMacRow(mac: PreviewStates.homeStudio, action: nil, isChosen: true, corner: HomeLayout.rowCorner) {}
      }
      .frame(width: PreviewStates.phoneWidth)
      .background(Palette.listCard)
    }
  }
#endif
