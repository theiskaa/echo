import SwiftUI

/// The keys row: the keys a touch screen lacks, on glass across the foot of the Mac's picture while the person controls
/// it, as the person arranged them (``KeyRowFit``), in three cards a gap apart: the left key's, Actions, the keys' with
/// More fixed at its end, and the tools', the arrows and the on-screen keyboard's key, each side card a circle as tall
/// as the row where one key stands alone, all on one centre line. Every key takes one cell, or its share of the
/// middle's room where its page leaves some, its face in one box, with room round its circle. Where every card fits
/// they stand together, centred, the keys from their card's start; where they don't, the side cards stand at the ends
/// and the middle's keys between them show whole, or scroll under a fade before More where they can't
/// (``KeyRowMiddle``), and at larger text, where the row may take two lines, they stand on a line of their own over the
/// side cards. More swaps the middle's keys for the shortcut keys in place, and back, the middle taking room for the
/// longer of the two so nothing round it moves, and the shorter spread over it
/// (``KeyRowFit/Layout/pageCell(swapped:)``); All Keys at their end opens the list of every key (``AllKeysPlace``).
/// `strip`, while there is one, stands right over the row, under the tip. The panel of the Mac's commands opens there
/// too while ⌘ is held (``CommandPanelView``), its commands and ⌘'s finger told in the row's own room. Its keys are
/// pressed as real keys (``KeyRowKeyFace``). While a finger holds the arrows' joystick its other keys dim. While input
/// doesn't go to the Mac its keys and tip are dimmed and take no touch, a finger on the cards only told
/// (``KeyRowDimmedTouch``), fading as input stops going and comes back; the strip stays as it is. Where a fold runs
/// down through the row, as on a Duo half open like a book, the cards part at it, so no key sits on the crease where
/// the row has the room (``KeyRowParting``). In Line the keys that act on the Mac and not on the line are drawn quiet
/// (``KeyRowCap``). A phone's or a folded Duo's row is this one at their width.
struct KeyRow<Strip: View>: View {
  let state: KeyRowState
  let send: (KeyRowEvent) -> Void
  let strip: Strip?
  /// Whether it may take two lines, in the height it is given then, as in its place under a picture.
  var stacks = false
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var scaled = KeyRowLayout.key
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // Whether a finger holds the arrows' joystick, as it says.
  @State private var arrowsHeld = false
  // The strip's height, as it last laid out.
  @State private var stripHeight: CGFloat = 0

  var body: some View {
    GeometryReader { room in
      row(
        layout(room.size.width),
        width: room.size.width,
        above: room.frame(in: KeyRowLayout.room).minY,
        fold: KeyRowParting.fold(room.reserved(divisionsOnly: true), width: room.size.width)
      )
      .coordinateSpace(KeyRowLayout.rowSpace)
    }
    .frame(height: stacks ? nil : KeyRowFit.height(key: scaled))
    .onPreferenceChange(ArrowsHeld.self) { arrowsHeld = $0 }
    .animation(Motion.strong(Motion.crossFade), value: arrowsHeld)
    .modifier(KeyRowPopupLayer())
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .animation(Motion.keysSwap, value: state.swapped)
    .animation(Motion.strong(Motion.crossFade), value: state.panel == nil)
    .animation(Motion.strong(Motion.crossFade), value: state.tip)
    .animation(Motion.strong(Motion.crossFade), value: strip == nil)
    .animation(Motion.strong(Motion.crossFade), value: state.isEnabled)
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
      shortcuts: state.shortcuts,
      stacks: stacks
    )
  }

  // The row's cards; the tip, the panel of the Mac's commands and the strip above it while they show, the panel no
  // taller than the room `above` the row leaves it under the window's bar. Its mode is told as it changes.
  private func row(
    _ layout: KeyRowFit.Layout,
    width: CGFloat,
    above: CGFloat,
    fold: ClosedRange<CGFloat>?
  ) -> some View {
    cards(layout, width: width, fold: fold)
      .modifier(KeyRowDimmedTouch(send: send))
      // Each key fades by its ink: in the row's container of glass the cards' own opacity doesn't show.
      .disabled(!state.isEnabled)
      .overlay(alignment: .top) {
        // On nothing as tall, so they stand above the row whatever their own height, and add none to the row's.
        Color.clear
          .frame(height: .zero)
          .overlay(alignment: .bottom) {
            VStack(alignment: .trailing, spacing: KeyRowLayout.lift) {
              Group {
                if let tip = state.rowTip {
                  NoteCard(note: tip.note, act: { send(tip.action) }, close: { send(.closeTip) })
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
              .disabled(!state.isEnabled)
              .opacity(state.isEnabled ? 1 : ControlLayout.disabled)
              if let strip {
                // Across the row's cards, edge to edge, where they stand.
                let span = KeyRowParting.span(layout, in: width, fold: fold)
                strip
                  .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.height
                  } action: { height in
                    stripHeight = height
                  }
                  .frame(width: span.upperBound - span.lowerBound)
                  .padding(.leading, span.lowerBound)
                  .frame(maxWidth: .infinity, alignment: .leading)
                  // Only a fade: grown as the panel is, it would hold what leaves it by its top, and its notes would
                  // drop over the keys as they fade.
                  .transition(AnyTransition(OpacityTransition()))
              }
            }
            .padding(.bottom, KeyRowLayout.lift)
            .frame(maxWidth: .infinity, alignment: .trailing)
          }
      }
      .onChange(of: layout.mode, initial: true) { _, mode in
        send(.laidOut(mode))
      }
  }

  // The cards, on one line, parted at a fold through it, or, stacked, on two. The middle's card is as wide as its
  // longer page, the person's keys or the shortcut keys, and More.
  private func cards(_ layout: KeyRowFit.Layout, width: CGFloat, fold: ClosedRange<CGFloat>?) -> some View {
    // Within a point, as cells that share a room rarely come to it exactly.
    let atEdge = KeyRowParting.span(layout, in: width, fold: fold).upperBound >= width - 1
    return KeyRowCardsLayout(stacked: layout.stacked, fold: fold) {
      if !layout.left.isEmpty {
        card(layout.left, cell: layout.leftCell, id: .left, atEdge: false)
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
      } else if layout.middleCells > .zero {
        middle(layout)
      }
      if !layout.right.isEmpty {
        card(layout.right, cell: layout.toolCell, id: .right, atEdge: atEdge)
      }
    }
  }

  private func card(_ keys: [KeyRowKey], cell: CGFloat, id: KeyRowGlassID, atEdge: Bool) -> some View {
    HStack(spacing: .zero) {
      ForEach(keys, id: \.self) { each in
        key(each, width: cell)
          .environment(\.keyReach, .of(each, in: keys, atEdge: atEdge))
      }
    }
    .padding(KeyRowLayout.padding)
    .glassCard(radius: corner)
    .keyRowCard(id)
  }

  // The middle's card where every key fits: the page showing spread over the room of the longer, swapping in place,
  // from the card's start where More stands at its end, else centred; then More.
  private func middle(_ layout: KeyRowFit.Layout) -> some View {
    let alignment: Alignment = layout.fixed.isEmpty ? .center : .leading
    return HStack(spacing: .zero) {
      ZStack(alignment: alignment) {
        page(layout.page(swapped: false), cell: layout.pageCell(swapped: false))
          .modifier(KeysSwapPage(shows: !state.swapped, waitsAbove: true))
        page(layout.page(swapped: true), cell: layout.pageCell(swapped: true))
          .modifier(KeysSwapPage(shows: state.swapped, waitsAbove: false))
      }
      .frame(width: CGFloat(layout.slots) * layout.cell, alignment: alignment)
      fixed(layout)
    }
    .padding(KeyRowLayout.padding)
    .glassCard(radius: corner)
    .keyRowCard(.middle)
  }

  // The keys fixed at the middle card's end: More.
  private func fixed(_ layout: KeyRowFit.Layout) -> some View {
    ForEach(layout.fixed, id: \.self) { each in
      key(each, width: layout.cell)
    }
  }

  // A page of the middle's keys, the modifiers parted from the others.
  private func page(_ keys: [KeyRowKey], cell: CGFloat) -> some View {
    let groups = KeyRowGroups(keys, key: side, cell: cell)
    return HStack(spacing: .zero) {
      ForEach(keys, id: \.self) { each in
        key(each, width: cell, shift: groups.shift(each))
      }
    }
  }

  // A key on a card.
  private func key(_ key: KeyRowKey, width: CGFloat, shift: CGFloat = .zero) -> some View {
    KeyRowFixedKey(
      state: state,
      key: key,
      width: width,
      height: side,
      shift: shift,
      arrowsHeld: arrowsHeld,
      send: send
    )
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
    .sampleOver(PreviewStates.wallpaper)
  }

  #Preview("At an iPhone 18 Pro's width and an iPhone SE's") {
    VStack(spacing: Spacing.l) {
      ForEach([386, 359], id: \.self) { width in
        KeyRow(state: PreviewStates.keyRow) { _ in }
          .frame(width: CGFloat(width))
      }
    }
    .sampleOver(PreviewStates.wallpaper)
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
    .sampleOver(PreviewStates.wallpaper)
  }

  #Preview("A modifier once and one locked, the shortcut keys swapped in, and paused, dark") {
    VStack(spacing: Spacing.xxl) {
      ForEach(PreviewStates.keyRows, id: \.name) { sample in
        KeyRow(state: sample.state) { _ in }
          .frame(width: 377)
      }
    }
    .sampleOver(PreviewStates.wallpaper)
    .preferredColorScheme(.dark)
  }
#endif
