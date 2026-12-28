import SwiftUI

/// A Mac's row on the home on iOS: one button, a tap on which opens the Mac, tries it again, pairs it or shows its
/// page, the same at any width; its icon on a tile, faded for a Mac away, its name, and where it stands in one line
/// that keeps to its first half where the row is narrow (``HomeLine``). At its end a paired Mac has the info button, a
/// quiet button of its own that shows the Mac's page, after "Switch" in blue where a tap leaves the Mac open here for
/// it; a Mac found nearby has "Pair" in blue, a sign, not a second
/// button, drawn as the blue capsule where pairing it is the one thing to do on the home; and a Mac being opened a
/// spinner, in the info button's place, so the one gives way to the other there and the words stay where they are.
/// Beside the page it is drawn chosen while its page shows. Where text is at an accessibility size the words stand
/// under the tile, the tile grows with the text, and the word for pairing goes under them where the two don't fit side
/// by side.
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
    HomeRowButton(isChosen: isChosen, outline: RoundedRectangle(cornerRadius: corner), tap: tap) {
      row
        .padding(.leading, HomeLayout.cardInset)
        .padding(.trailing, mac.action.endsInSlot ? HomeLayout.infoInset : HomeLayout.cardInset)
        .padding(.vertical, HomeLayout.rowRise)
        .frame(maxWidth: .infinity, minHeight: HomeLayout.row, alignment: .leading)
    }
    // Under the info button, which these words would otherwise be said for too.
    .accessibilityLabel(mac.summary.spoken)
    .accessibilityHint(mac.hint)
    .accessibilityAddTraits(isChosen ? .isSelected : [])
    .overlay(alignment: wordsUnder ? .topTrailing : .trailing) {
      if mac.action.hasInfo {
        Button(action: info) {
          Image(systemName: "info.circle")
            .font(Typography.rowInfo)
            .foregroundStyle(Colors.secondaryLabel)
            .frame(width: infoSide, height: infoSide)
            .contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .padding(.trailing, HomeLayout.infoInset)
        // Beside the tile where the words stand under it, as the slot it stands over is.
        .padding(.top, wordsUnder ? HomeLayout.rowRise + max(.zero, tileSide - infoSide) / 2 : .zero)
        .accessibilityLabel(mac.info)
        .transition(.opacity)
      }
    }
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: mac)
    // The list moves the row as one: a change in it, on a move of its own, would carry its words out of step with its
    // card.
    .geometryGroup()
  }

  // The tile and the words, then the row's end; where text is at an accessibility size the word for pairing goes under
  // them where the two don't fit side by side, and the info button's room stands beside the tile, the words under both
  // at the row's whole width, and Switch under those, so the name and the line wrap between whole words and none is cut
  // or broken. The words stay one view whatever the end, so a change of where the Mac stands changes them in place.
  @ViewBuilder private var row: some View {
    if !mac.action.endsInSlot && ControlLayout.controlMayGoUnder(at: textSize) {
      BesideOrUnderLayout(gap: HomeLayout.gap, spacing: Spacing.s) {
        lead
        end
      }
    } else if wordsUnder {
      VStack(alignment: .leading, spacing: Spacing.s) {
        HStack(spacing: HomeLayout.gap) {
          tile
          Spacer(minLength: 0)
          slot
        }
        words
        if case .switchTo(let word) = mac.action {
          switchWord(word)
        }
      }
    } else {
      HStack(spacing: HomeLayout.gap) {
        lead
          .frame(maxWidth: .infinity, alignment: .leading)
        end
      }
    }
  }

  // Whether the words stand under the tile and the row's end, as where text is at an accessibility size the row's end
  // is the info button's room.
  private var wordsUnder: Bool {
    mac.action.endsInSlot && textSize.isAccessibilitySize
  }

  private var words: some View {
    VStack(alignment: .leading, spacing: Typography.lineGap) {
      Text(mac.summary.name)
        .font(isChosen ? Typography.headline : Typography.name)
        // A long name is cut after the lines it may take; where text is at an accessibility size, when the words stand
        // under the tile, it is never cut, as the name says which Mac the row is.
        .lineLimit(textSize.isAccessibilitySize ? nil : HomeLayout.nameLines)
        .fixedSize(horizontal: false, vertical: textSize.isAccessibilitySize)
      HomeLine(line: mac.summary.line, status: mac.summary.status, dot: mac.summary.dot?.color)
        .font(Typography.caption)
        .foregroundStyle(Colors.secondaryLabel)
        .contentTransition(.opacity)
    }
    .multilineTextAlignment(.leading)
  }

  // The tile and the words: side by side, or, where text is at an accessibility size, the words under the tile at the
  // row's whole width, so no word of them breaks.
  private var lead: some View {
    leadLayout {
      tile
      words
    }
  }

  private var tile: some View {
    Tile(
      symbol: mac.summary.symbol,
      side: tileSide,
      iconSize: HomeLayout.tileIcon * tileScale,
      shape: .square,
      corner: HomeLayout.tileCorner,
      foreground: mac.summary.isDimmed ? Colors.resting : .primary
    )
  }

  private var tileSide: CGFloat {
    HomeLayout.tile * tileScale
  }

  private var leadLayout: AnyLayout {
    textSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s))
      : AnyLayout(HStackLayout(spacing: HomeLayout.gap))
  }

  // The row's end: the word for pairing, or the info button's room, where a spinner turns while the Mac opens and the
  // info button, a button of its own over the row, stands otherwise.
  @ViewBuilder private var end: some View {
    switch mac.action {
    case .pair(let word, _):
      if mac.isPrimary {
        // The capsule's look alone: the row takes the tap.
        Button(word, action: tap)
          .buttonStyle(.capsule(.primary, .small))
          .allowsHitTesting(false)
          .accessibilityHidden(true)
          .transition(.opacity)
      } else {
        Text(word)
          .font(Typography.body)
          .foregroundStyle(Colors.accentInk)
          .accessibilityHidden(true)
          .transition(.opacity)
      }
    case .switchTo(let word):
      HStack(spacing: .zero) {
        switchWord(word)
        slot
      }
      .transition(.opacity)
    case .busy, .open, .page:
      slot
    }
  }

  private func switchWord(_ word: String) -> some View {
    Text(word)
      .font(Typography.body)
      .foregroundStyle(Colors.accentInk)
      .accessibilityHidden(true)
  }

  // The info button's room, where a spinner turns while the Mac opens.
  private var slot: some View {
    StateSlot(value: mac.action == .busy) { busy in
      if busy {
        ProgressView()
      }
    }
    .frame(width: infoSide, height: infoSide)
  }
}

#if DEBUG
  #Preview("Ready, away, found nearby, found before any Mac is paired, being opened and chosen, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.xxs) {
        ForEach(PreviewStates.homeMacs + [PreviewStates.homeFoundNearby]) { mac in
          HomeMacRow(mac: mac, isChosen: false, corner: HomeLayout.pressCorner(oneColumn: true), tap: {}, info: {})
        }
        ForEach(PreviewStates.mobileHomeFound(paired: false).home.nearby) { mac in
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
      .background(Colors.listCard)
    }
  }
#endif
