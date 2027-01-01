import SwiftUI

/// What stands in the keys row's place while the person watches a Mac they may control: Take Control under the thumb,
/// as wide as the row's cards will stand, after Actions, each where the row's own cards come
/// (``KeyRowFit``), at any width and text size, and either side of a fold down through the row, as the cards part there
/// (``KeyRowParting``). It belongs to the screen, not to the picture, so a zoom or a pan moves
/// nothing of it. Its glass is named as the row's cards are (``KeyRowGlassID``), so in the row's container Take Control
/// opens into the keys as Actions stays where it is, and Watch closes them again. Take Control shows the control
/// shortcut beside its words once a hardware keyboard was used, which gives way first where the bar is narrow
/// (``TakeControlLabel``). While the link is tried again Take Control greys in place and Actions still opens.
struct WatchingBar: View {
  let bar: WatchingBarState
  /// Whether the row may take two lines, as ``KeyRow/stacks`` says.
  var stacks = false
  /// The tallest a key of the row stands, as ``KeyRow/mostKey`` says.
  var mostKey: CGFloat = .infinity
  let take: () -> Void
  /// Opens the command palette, as Actions on the row does.
  let actions: () -> Void
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var grown = KeyRowLayout.key

  var body: some View {
    // Laid out as the row lays out its cards, so the two stand in one place.
    GeometryReader { room in
      let fold = KeyRowParting.fold(room.reserved(divisionsOnly: true), width: room.size.width)
      let layout = KeyRowFit.layout(
        width: room.size.width,
        key: scaled,
        cards: bar.cards,
        stacks: stacks,
        clear: fold
      )
      let stand = KeyRowParting.watching(
        layout,
        in: room.size.width,
        fold: fold,
        actions: height
      )
      KeyRowCardsLayout(stacked: layout.stacked, gap: stand.gap) {
        actionsButton(layout)
        takeControl(layout)
      }
      .frame(width: stand.span.upperBound - stand.span.lowerBound)
      .padding(.leading, stand.span.lowerBound)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .frame(height: stacks ? nil : height)
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .animation(Motion.strong(Motion.crossFade), value: bar.reconnecting)
  }

  private func takeControl(_ layout: KeyRowFit.Layout) -> some View {
    Button(action: take) {
      TakeControlLabel(bar: bar)
    }
    .buttonStyle(TakeControlStyle())
    .disabled(bar.reconnecting)
    .accessibilityHint(bar.note)
    .frame(height: height)
    .modifier(KeyRowSwapFade())
    .glassCard(radius: height / 2)
    .modifier(KeyRowGlassMark(id: layout.widest))
  }

  // Actions, on a round card of its own as on the row.
  private func actionsButton(_ layout: KeyRowFit.Layout) -> some View {
    Button(action: actions) {
      KeyRowGlyph(face: .symbol(KeyRowSymbols.palette))
        .environment(\.keyFaceScale, KeyRowFit.key(scaled) / KeyRowFit.key(grown))
        .frame(width: height, height: height)
        .contentShape(Circle())
        .modifier(PointerLight(outline: .circle))
    }
    .buttonStyle(.plain)
    .modifier(KeyRowSwapFade(stays: layout.left.first == .palette))
    .glassCard(radius: height / 2)
    .keyRowCard(.left)
    .named(bar.actions)
    .accessibilityShowsLargeContentViewer {
      Label(bar.actions, systemImage: KeyRowSymbols.palette)
    }
  }

  // A key's height at the person's text size, or shorter where a fold holds the row's keys so.
  private var scaled: CGFloat {
    min(grown, mostKey)
  }

  // The row's height, which the bar takes.
  private var height: CGFloat {
    KeyRowFit.height(key: scaled)
  }
}

#if DEBUG
  #Preview("At an upright iPad's width and a phone's, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach([728, 377], id: \.self) { width in
          WatchingBar(bar: PreviewStates.watchingBar, take: {}, actions: {})
            .frame(width: CGFloat(width))
        }
      }
      .padding()
      .background(PreviewStates.wallpaper)
    }
  }

  #Preview("On a phone, and there while reconnecting, at the default and the largest text") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach([DynamicTypeSize.large, .accessibility5], id: \.self) { size in
          ForEach([false, true], id: \.self) { reconnecting in
            WatchingBar(
              bar: reconnecting ? PreviewStates.watchingBarReconnecting : PreviewStates.watchingBar,
              take: {},
              actions: {}
            )
            .frame(width: 377)
          }
          .dynamicTypeSize(size)
        }
      }
      .padding()
      .background(PreviewStates.wallpaper)
    }
  }
#endif
