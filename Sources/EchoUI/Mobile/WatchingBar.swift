import SwiftUI

/// What stands in the keys row's place while the person watches a Mac they may control: one pane of glass where the
/// row's cards will stand, its edges, height, corner and middle theirs at any width and text size, holding the eye,
/// that touches stay here, and Take Control under the thumb. It belongs to the screen, not to the picture, so a zoom
/// or a pan moves nothing of it. Its glass is named as the row's widest card (``KeyRowGlassID``), so in the row's
/// container Take Control turns it into that card as the others come out of it, and Watch takes them back into it.
/// Take Control shows the control shortcut beside its words once a hardware keyboard was used. Where the bar is
/// narrow, the shortcut gives way first, then the note, then the eye, and last Take Control's words shrink, so the
/// button never leaves the bar. Only Take Control takes a touch.
struct WatchingBar: View {
  let bar: WatchingBarState
  let take: () -> Void
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var scaled = KeyRowLayout.key

  var body: some View {
    // Laid out as the row lays out its cards, so the two stand in one place.
    GeometryReader { room in
      let layout = KeyRowFit.layout(width: room.size.width, key: scaled, cards: bar.cards)
      words
        .frame(width: layout.span(in: room.size.width), height: height)
        .glassCard(radius: height / 2)
        .modifier(KeyRowGlassMark(id: layout.widest))
        .frame(maxWidth: .infinity)
    }
    .frame(height: height)
    .dynamicTypeSize(...KeyRowLayout.largestText)
  }

  // What the bar holds, as much as fits.
  private var words: some View {
    ViewThatFits(in: .horizontal) {
      content(noted: true, eyed: true, keys: true)
      content(noted: true, eyed: true, keys: false)
      content(noted: false, eyed: true, keys: false)
      content(noted: false, eyed: false, keys: false)
      content(noted: false, eyed: false, keys: false, shrinks: true)
    }
  }

  // The eye and the note at the leading end, when they show, and Take Control at the trailing end.
  private func content(noted: Bool, eyed: Bool, keys: Bool, shrinks: Bool = false) -> some View {
    HStack(spacing: .zero) {
      if eyed {
        HStack(spacing: WatchingBarLayout.gap) {
          Image(systemName: Self.symbol)
            .accessibilityHidden(true)
          if noted {
            Text(bar.note)
              .lineLimit(1)
              .fixedSize()
          }
        }
        .font(Typography.small)
        .foregroundStyle(.secondary)
        .padding(.leading, WatchingBarLayout.lead)
        .accessibilityElement(children: .combine)
      }
      Spacer(minLength: eyed ? WatchingBarLayout.buttonGap : .zero)
      Button(action: take) {
        label(keys: keys)
          .font(Typography.pageButton)
          .lineLimit(1)
          .minimumScaleFactor(shrinks ? WatchingBarLayout.leastScale : 1)
      }
      .buttonStyle(.capsule(.primary, .large))
      .fixedSize(horizontal: !shrinks, vertical: false)
    }
    .padding(WatchingBarLayout.inset)
  }

  private func label(keys shown: Bool) -> some View {
    HStack(spacing: Spacing.s) {
      Label(bar.take, systemImage: Self.takeSymbol)
      if shown, let keys = bar.keys {
        Text(keys)
          .foregroundStyle(Palette.onAccent.opacity(WatchingBarLayout.keysInk))
      }
    }
  }

  // The row's height at the person's text size, which the bar takes.
  private var height: CGFloat {
    KeyRowFit.height(key: scaled)
  }

  // The eye, as the bar's button shows watching.
  private static let symbol = "eye"
  // The pointer, as the bar's button shows controlling.
  private static let takeSymbol = "cursorarrow"
}

#if DEBUG
  #Preview("At an upright iPad's width and a phone's, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach([728, 377], id: \.self) { width in
          WatchingBar(bar: PreviewStates.watchingBar) {}
            .frame(width: CGFloat(width))
        }
      }
      .padding()
      .background(PreviewStates.wallpaper)
    }
  }
#endif
