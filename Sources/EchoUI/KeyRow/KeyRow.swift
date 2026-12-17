import SwiftUI

/// The keys row: the keys a touch screen lacks, on glass across the foot of the Mac's picture while the person controls
/// it, as the person arranged them (``KeyRowFit``), in three cards a gap apart: the left key's, the keys' with More
/// fixed at its end, and the tools', on an iPhone Actions, the arrows and the on-screen keyboard's key, a circle as
/// tall as the row where one stands alone, all on one centre line. Every key takes one cell, its face in one box, with
/// room round its circle. Where every card fits they stand together, centred, the keys from their card's start; where
/// they don't, the side cards stand at the ends and the middle's keys between them scroll under a fade before More,
/// never squeezed (``KeyRowMiddle``). More swaps the middle's keys for the shortcut keys in place, and back, the middle
/// taking room for the longer of the two so nothing round it moves; All Keys at their end opens the list of every key
/// (``AllKeysAnchor``). `strip`, while there is one, stands right over the row, under the tip. The panel of the Mac's
/// commands opens there too while ⌘ is held (``CommandPanelView``), its commands and ⌘'s finger told in the row's own
/// room. Its keys are pressed as real keys (``KeyRowKeyFace``). While a finger holds the arrows' joystick its other
/// keys dim. While input doesn't go to the Mac its keys and tip are dimmed and take no touch, fading as input stops
/// going and comes back; the strip stays as it is. As the person watches, under the trackpad, each key but Actions is
/// dimmed on its own and a tap on it asks for the tip, which stays live (``KeyRowWaitsForControl``). In Line the keys
/// that act on the Mac and not on the line are drawn quiet (``KeyRowCap``). A phone's or a folded Duo's row is this one
/// at their width.
struct KeyRow<Strip: View>: View {
  let state: KeyRowState
  let send: (KeyRowEvent) -> Void
  let strip: Strip?
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var scaled = KeyRowLayout.key
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // Whether a finger holds the arrows' joystick, as it says.
  @State private var arrowsHeld = false
  // The strip's height, as it last laid out.
  @State private var stripHeight: CGFloat = 0

  var body: some View {
    GeometryReader { room in
      row(layout(room.size.width), width: room.size.width, above: room.frame(in: KeyRowLayout.room).minY)
        .coordinateSpace(KeyRowLayout.rowSpace)
    }
    .frame(height: KeyRowFit.height(key: scaled))
    .onPreferenceChange(ArrowsHeld.self) { arrowsHeld = $0 }
    .animation(Motion.strong(Motion.crossFade), value: arrowsHeld)
    .modifier(KeyRowPopupLayer())
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .animation(Motion.keysSwap, value: state.swapped)
    .animation(Motion.strong(Motion.crossFade), value: state.panel == nil)
    .animation(Motion.strong(Motion.crossFade), value: state.tip)
    .animation(Motion.strong(Motion.crossFade), value: strip == nil)
    .animation(Motion.strong(Motion.crossFade), value: state.isEnabled)
    .animation(Motion.strong(Motion.crossFade), value: state.watching)
  }

  // What the strip takes of the room above the row while it shows, the gap over it included.
  private var stripRoom: CGFloat {
    strip == nil ? .zero : stripHeight + KeyRowLayout.lift
  }

  private func layout(_ width: CGFloat) -> KeyRowFit.Layout {
    KeyRowFit.layout(
      width: width,
      key: scaled,
      left: state.left,
      middle: state.middle,
      right: state.right,
      shortcuts: state.shortcuts
    )
  }

  // The row's cards; the tip, the panel of the Mac's commands and the strip above it while they show, the panel no
  // taller than the room `above` the row leaves it under the window's bar. Its mode is told as it changes.
  private func row(_ layout: KeyRowFit.Layout, width: CGFloat, above: CGFloat) -> some View {
    cards(layout)
      .disabled(state.dimmed)
      .opacity(state.dimmed ? ControlLayout.disabled : 1)
      .overlay(alignment: .top) {
        // On nothing as tall, so they stand above the row whatever their own height, and add none to the row's.
        Color.clear
          .frame(height: .zero)
          .overlay(alignment: .bottom) {
            VStack(alignment: .trailing, spacing: KeyRowLayout.lift) {
              Group {
                // The panel of the Mac's commands in the tip's place while it is open, as the rail has it.
                if let tip = state.tip, state.panel == nil {
                  KeyRowTipView(tip: tip) { send(tip.action) }
                    .transition(AnyTransition(OpacityTransition()))
                }
                if let panel = state.panel {
                  CommandPanelView(
                    state: panel,
                    width: width,
                    key: scaled,
                    room: above - KeyRowLayout.lift - KeyRowLayout.panelMargin - stripRoom,
                    send: send
                  )
                  .frame(maxWidth: .infinity)
                  .transition(panelMotion)
                }
              }
              .disabled(state.dimmed)
              .opacity(state.dimmed ? ControlLayout.disabled : 1)
              if let strip {
                // Across the row's cards, edge to edge, centred as they are where they fit.
                strip
                  .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.height
                  } action: { height in
                    stripHeight = height
                  }
                  .frame(width: TypingRowLayout.width(over: layout, in: width))
                  .frame(maxWidth: .infinity)
                  .transition(panelMotion)
              }
            }
            .padding(.bottom, KeyRowLayout.lift)
            .frame(maxWidth: .infinity, alignment: .trailing)
          }
      }
      .onChange(of: width, initial: true) {
        send(.laidOut(layout.mode, width: width))
      }
      .onChange(of: layout.mode) { _, mode in
        send(.laidOut(mode, width: width))
      }
  }

  // The cards: together and centred where they fit, else across the width with the middle's keys
  // scrolling. The middle's card is as wide as its longer page, the person's keys or the shortcut keys, and More.
  private func cards(_ layout: KeyRowFit.Layout) -> some View {
    HStack(spacing: KeyRowLayout.cardGap) {
      if !layout.left.isEmpty {
        card(layout.left, cell: layout.cell, id: .left)
      }
      if layout.scrolls {
        // Its cells share the room the side cards leave, so the cards take the width exactly.
        KeyRowMiddle(
          layout: layout,
          state: state,
          corner: corner,
          dimmed: arrowsHeld,
          send: send
        ) {
          fixed(layout)
        }
        .id(layout.middle)
        .frame(maxWidth: .infinity, alignment: .leading)
      } else if layout.middleCells > .zero {
        middle(layout)
      }
      if !layout.right.isEmpty {
        card(layout.right, cell: layout.toolCell, id: .right)
      }
    }
    .frame(maxWidth: .infinity)
  }

  private func card(_ keys: [KeyRowKey], cell: CGFloat, id: KeyRowGlassID) -> some View {
    HStack(spacing: .zero) {
      ForEach(keys, id: \.self) { each in
        key(each, width: cell)
      }
    }
    .padding(KeyRowLayout.padding)
    .glassCard(radius: corner)
    .modifier(KeyRowGlassMark(id: id))
  }

  // The middle's card where every key fits: the page showing in room for the longer, swapping in place, from the
  // card's start where More stands at its end, else centred; then More.
  private func middle(_ layout: KeyRowFit.Layout) -> some View {
    let alignment: Alignment = layout.fixed.isEmpty ? .center : .leading
    return HStack(spacing: .zero) {
      ZStack(alignment: alignment) {
        page(layout.page(swapped: false), cell: layout.cell)
          .modifier(KeysSwapPage(shows: !state.swapped, waitsAbove: true))
        page(layout.page(swapped: true), cell: layout.cell)
          .modifier(KeysSwapPage(shows: state.swapped, waitsAbove: false))
      }
      .frame(width: CGFloat(layout.slots) * layout.cell, alignment: alignment)
      fixed(layout)
    }
    .padding(KeyRowLayout.padding)
    .glassCard(radius: corner)
    .modifier(KeyRowGlassMark(id: .middle))
  }

  // The keys fixed at the middle card's end: More.
  private func fixed(_ layout: KeyRowFit.Layout) -> some View {
    ForEach(layout.fixed, id: \.self) { each in
      key(each, width: layout.cell)
    }
  }

  // A page of the middle's keys.
  private func page(_ keys: [KeyRowKey], cell: CGFloat) -> some View {
    HStack(spacing: .zero) {
      ForEach(keys, id: \.self) { each in
        key(each, width: cell)
      }
    }
  }

  // A key on a card.
  private func key(_ key: KeyRowKey, width: CGFloat) -> some View {
    KeyRowFixedKey(state: state, key: key, width: width, height: side, arrowsHeld: arrowsHeld, send: send)
  }

  private var panelMotion: AnyTransition {
    .keyRowPanel(from: .bottom, reduceMotion: reduceMotion)
  }

  private var side: CGFloat {
    KeyRowFit.key(scaled)
  }

  // The glass's corner: a capsule's, at the row's height.
  private var corner: CGFloat {
    KeyRowFit.height(key: scaled) / 2
  }
}

extension KeyRow where Strip == EmptyView {
  /// A row with no strip over it.
  ///
  /// - Parameters:
  ///   - state: What it draws.
  ///   - send: Receives what the person does.
  init(state: KeyRowState, send: @escaping (KeyRowEvent) -> Void) {
    self.init(state: state, send: send, strip: nil)
  }
}

#if DEBUG
  #Preview("At a wide window's width, an upright iPad's, and a phone's") {
    VStack(spacing: Spacing.l) {
      ForEach([1357, 728, 377], id: \.self) { width in
        KeyRow(state: PreviewStates.keyRow) { _ in }
          .frame(width: CGFloat(width))
      }
    }
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }

  #Preview("An iPhone's row, Actions before the arrows, at an iPhone 18 Pro's width and an iPhone SE's") {
    VStack(spacing: Spacing.l) {
      ForEach([386, 359], id: \.self) { width in
        KeyRow(state: SampleDevice.iPhone.samples { PreviewStates.keyRow }) { _ in }
          .frame(width: CGFloat(width))
      }
    }
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }

  #Preview("At a phone's width without and with a hardware keyboard, at the default and the largest text") {
    VStack(spacing: Spacing.l) {
      ForEach([DynamicTypeSize.large, .accessibility5], id: \.self) { size in
        ForEach([PreviewStates.keyRow, PreviewStates.keyRowHardware], id: \.right) { row in
          KeyRow(state: row) { _ in }
            .frame(width: 386)
        }
        .dynamicTypeSize(size)
      }
    }
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }

  #Preview("An iPhone's row dimmed as the person watches, Actions live, and the tip after a tap on another key") {
    VStack(spacing: Spacing.xxl) {
      ForEach([false, true], id: \.self) { tapped in
        KeyRow(state: SampleDevice.iPhone.samples { PreviewStates.keyRowWatching(tapped: tapped) }) { _ in }
          .frame(width: 386)
      }
    }
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }

  #Preview("A modifier once and one locked, the shortcut keys swapped in, and paused, dark") {
    VStack(spacing: Spacing.xxl) {
      ForEach(PreviewStates.keyRows, id: \.name) { sample in
        KeyRow(state: sample.state) { _ in }
          .frame(width: 377)
      }
    }
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
    .preferredColorScheme(.dark)
  }
#endif
