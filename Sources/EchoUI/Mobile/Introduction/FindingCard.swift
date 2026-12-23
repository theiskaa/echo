import SwiftUI

/// The card of a Mac found, on iOS: its kind on a tile, its name, where it is, and Pair, which rests while a Mac
/// connects. Where text is at an accessibility size Pair goes under the words if the two don't fit side by side.
struct FindingCard: View {
  let mac: NearbyMacState
  /// "Pair".
  let pair: String
  /// Whether Return presses Pair.
  let takesReturn: Bool
  let press: () -> Void
  @Environment(\.dynamicTypeSize) private var textSize
  @ScaledMetric(relativeTo: FormLook.tileGrowth) private var tileScale: CGFloat = 1

  var body: some View {
    row
      .padding(IntroductionLayout.foundInset)
      .frame(maxWidth: .infinity, minHeight: IntroductionLayout.foundCard, alignment: .leading)
      .background(Colors.introductionCard, in: RoundedRectangle(cornerRadius: IntroductionLayout.cardCorner))
      .accessibilityElement(children: .combine)
  }

  @ViewBuilder private var row: some View {
    if ControlLayout.controlMayGoUnder(at: textSize) {
      BesideOrUnderLayout(gap: Spacing.m, spacing: Spacing.m) {
        lead
        button
      }
    } else {
      HStack(spacing: Spacing.m) {
        lead
        Spacer(minLength: 0)
        button
      }
    }
  }

  private var lead: some View {
    HStack(spacing: Spacing.m) {
      Tile(
        symbol: mac.symbol,
        side: IntroductionLayout.foundTile * tileScale,
        iconSize: IntroductionLayout.foundSymbol * tileScale,
        foreground: mac.isDimmed ? Colors.resting : .primary
      )
      VStack(alignment: .leading, spacing: Typography.lineGap) {
        Text(mac.name)
          .font(Typography.headline)
        StateLine(detail: mac.detail, dot: mac.dot?.color)
          .font(Typography.small)
          .foregroundStyle(.secondary)
      }
      .multilineTextAlignment(.leading)
      .fixedSize(horizontal: false, vertical: true)
    }
  }

  private var button: some View {
    Button(pair, action: press)
      .buttonStyle(.capsule(.primary, .small))
      .keyboardShortcut(takesReturn ? .defaultAction : nil)
      .disabled(!mac.canPair)
  }
}

#if DEBUG
  #Preview("A Mac found, one that connects and one with a long name, light and dark") {
    LightAndDark {
      VStack(spacing: IntroductionLayout.stackedGap) {
        ForEach(PreviewStates.introductionNearby + [PreviewStates.introductionOpening]) { mac in
          FindingCard(mac: mac, pair: PreviewStates.introductionPair, takesReturn: false) {}
        }
      }
      .frame(width: PreviewStates.phoneWidth)
      .padding()
      .background(Colors.page)
    }
  }
#endif
