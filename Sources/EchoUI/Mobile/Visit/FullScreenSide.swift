import SwiftUI

/// What one side of full screen brings, top to bottom: over all but the person's keys the round button that leaves full
/// screen, and under it Actions and the keys' tools (``RailTools``); or the button of the Mac's windows and the
/// person's keys (``KeyRail``), beside which what they open stands; or while the person watches, Actions and Take
/// Control on glass of their own.
struct FullScreenSide: View {
  let state: FullScreenSidesState.Side
  let side: StageStand.Side
  /// "Exit Full Screen".
  let exit: String
  /// The keys; nil while none send, as while the person watches.
  let keys: KeyRowState?
  /// The button of the Mac's windows; nil while the Mac doesn't name them.
  let windows: WindowsButtonState?
  /// What stands at the thumb while the person watches a Mac they may control; nil otherwise.
  let watching: WatchingBarState?
  /// How wide what opens beside the keys may be.
  let panelWidth: CGFloat
  /// Something on it was used.
  let use: (MobileEvent) -> Void
  /// A key on it was used.
  let press: (KeyRowEvent) -> Void
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var key = KeyRowLayout.key

  var body: some View {
    VStack(spacing: RailLayout.spacing) {
      if state.exits {
        RailButton(name: exit, symbol: Self.exitSymbol, width: width) { use(.main(.toggleFullScreen)) }
          .background { FullScreenGround() }
      }
      switch state.content {
      case .tools: tools
      case .keys: keyboard
      case .ways: ways
      case .exit: EmptyView()
      }
    }
    .frame(width: width)
  }

  @ViewBuilder private var tools: some View {
    if let keys {
      RailTools(state: keys, send: press)
        .frame(maxHeight: height(RailKeys.cards(keys.cards).tools.count))
        .background { FullScreenGround() }
    }
  }

  @ViewBuilder private var keyboard: some View {
    if let windows {
      WindowsButton(state: windows, grouped: true, send: press)
        .frame(width: width, height: width)
        .glassEffect(.regular.interactive(), in: .circle)
        .background { FullScreenGround() }
        .dynamicTypeSize(...RailLayout.largestText)
    }
    if let keys {
      KeyRail(state: keys, side: side, panelWidth: panelWidth, filesTop: nil, send: press)
        .frame(maxHeight: height(RailKeys.cards(keys.cards).keys.count))
        .background { keysGround(keys) }
        .alignmentGuide(.cardFoot) { [key, cards = RailKeys.cards(keys.cards), swapped = keys.swapped] in
          Self.keysCard(cards, swapped: swapped, key: key, in: $0.height)
        }
    }
  }

  @ViewBuilder private var ways: some View {
    if let watching {
      RailWatching(state: watching, send: use)
        .padding(.top, KeyRowLayout.padding)
        // Clear of the foot's round end, which the words would reach.
        .padding(.bottom, width / 2)
        .glassEffect(.regular, in: .rect(cornerRadius: width / 2))
        .background { FullScreenGround() }
    }
  }

  // The keys' card stands at the top of its room, which it leaves some of where its lines scroll, or its other page is
  // the longer.
  private func keysGround(_ keys: KeyRowState) -> some View {
    GeometryReader { room in
      FullScreenGround()
        .frame(height: Self.keysCard(RailKeys.cards(keys.cards), swapped: keys.swapped, key: key, in: room.size.height))
        .animation(Motion.keysSwap, value: keys.swapped)
    }
  }

  // How tall the keys' card stands in a room `height` tall. Off the main actor, as SwiftUI may lay out on a thread of
  // its own.
  nonisolated private static func keysCard(
    _ cards: RailKeys.Cards,
    swapped: Bool,
    key: CGFloat,
    in height: CGFloat
  ) -> CGFloat {
    KeyRowFit.rail(height: height, key: key, lines: cards.keys.count)
      .card(filled: cards.filled(swapped: swapped))
  }

  // A card of so many keys, each at its own height; less where the glass is lower, whose lines share it.
  private func height(_ lines: Int) -> CGFloat {
    KeyRowFit.key(key) * CGFloat(lines) + KeyRowLayout.padding * 2
  }

  private var width: CGFloat {
    RailLayout.width(key: key)
  }

  private static let exitSymbol = "arrow.down.right.and.arrow.up.left"
}

#if DEBUG
  #Preview("Tools under the way out, the keys, and while watching; light and dark") {
    LightAndDark {
      HStack(alignment: .top, spacing: Spacing.xl) {
        ForEach([FullScreenSidesState.Content.tools, .keys, .ways], id: \.self) { content in
          FullScreenSide(
            state: FullScreenSidesState.Side(content, isOut: true),
            side: .trailing,
            exit: "Exit Full Screen",
            keys: PreviewStates.keyRow,
            windows: WindowsButtonState(title: "Windows"),
            watching: PreviewStates.watchingBar,
            panelWidth: PreviewStates.phoneWidth,
            use: { _ in },
            press: { _ in }
          )
        }
      }
      .coordinateSpace(KeyRowLayout.rowSpace)
      .coordinateSpace(KeyRowLayout.room)
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
