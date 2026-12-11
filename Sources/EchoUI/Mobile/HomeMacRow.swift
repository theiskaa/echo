import SwiftUI

/// A Mac's row on the home on iOS, one button: its icon on a tile, its name, where it stands in one line, and at its
/// end what a tap does while the window is one column wide: a grey pill with a word, a chevron, or a spinner. The pill
/// is a sign, not a second button. With room for the list and the page a tap chooses the row, nothing stands at its
/// end, and it is drawn chosen while its page shows. Where text is at an accessibility size, what stands at the end
/// goes under the words where the two don't fit side by side, and the tile grows with the text.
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
        Tile(
          symbol: mac.symbol,
          side: HomeLayout.tile * tileScale,
          iconSize: HomeLayout.tileIcon * tileScale,
          shape: .square,
          corner: HomeLayout.tileCorner,
          foreground: mac.isDimmed ? Palette.resting : .primary
        )
        if ControlLayout.controlMayGoUnder(at: textSize) {
          BesideOrUnderLayout(gap: HomeLayout.gap, spacing: Spacing.s) {
            words
            end
          }
        } else {
          words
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
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(mac.spoken)
    .accessibilityHint(action == nil ? "" : mac.hint)
    .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
  }

  private var words: some View {
    VStack(alignment: .leading, spacing: Typography.lineGap) {
      Text(mac.name)
        .font(isChosen ? Typography.headline : Typography.name)
        .foregroundStyle(mac.isDimmed ? .secondary : .primary)
      StateLine(detail: mac.line, dot: mac.dot?.color, dotTransition: AnyTransition(.scale.combined(with: .opacity)))
        .font(Typography.caption)
        .foregroundStyle(mac.isDimmed ? .tertiary : .secondary)
        .contentTransition(.opacity)
    }
    .lineLimit(textSize.isAccessibilitySize ? 2 : 1)
    .multilineTextAlignment(.leading)
  }

  @ViewBuilder private var end: some View {
    switch action {
    case .open(let word):
      Button(word) {}
        .buttonStyle(.capsule(.quiet, .small))
        .allowsHitTesting(false)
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
