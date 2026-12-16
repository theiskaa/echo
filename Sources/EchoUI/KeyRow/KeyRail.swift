import SwiftUI

/// The keys row's keys standing in the rail beside a sideways picture (``RailKeys``): the keys' card, two keys to a
/// line, which takes the rail's room left, its lines sharing it where a key's height each is too much, and scrolls,
/// whole lines only, where even a row's cell each is (``KeyRowFit/rail(height:key:lines:pinned:tools:)``); under it,
/// at the rail's foot under the thumb, the tools' card, the arrows and the on-screen keyboard's key, a circle where one
/// stands alone, as on the row. Every key takes one cell, a key's height across, and presses as on the row
/// (``KeyRowKeyFace``), except in lines that scroll, where a key's press waits for the lift or the hold
/// (``KeyRowTouch``), so a finger that scrolls them presses nothing. More swaps the middle's keys for the shortcut keys
/// in their cells, and back, More and the tools staying where they stand; lines that scroll keep each page's place,
/// and only lines with a key of the page showing are scrolled to. More's line ends the keys' card and stays in view as
/// the lines above it scroll, All Keys beside More while the shortcut keys show, and opens the list of every key from
/// itself
/// (``AllKeysAnchor``). The row's tip grows from beside the keys' card over the picture's near side, its foot on More's
/// line; the panel of the Mac's commands opens there instead while ⌘ is held (``CommandPanelView``), its commands and
/// ⌘'s finger told in the rail's own room. While a finger holds the joystick the other keys dim; while input doesn't go
/// to the Mac its keys and tip are dimmed and take no touch.
struct KeyRail: View {
  let state: KeyRowState
  /// Which side of the page the rail stands on, so the panel grows toward the picture and the tools face the edge.
  let side: StageStand.Side
  /// How wide the panel of the Mac's commands is, over the picture's room.
  let panelWidth: CGFloat
  let send: (KeyRowEvent) -> Void
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var scaled = KeyRowLayout.key
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(KeyRowBeat.self) private var beat: KeyRowBeat?
  @State private var arrowsHeld = false
  // How far down the rail's room the keys' card's foot stands, which the panel of the Mac's commands stands on.
  @State private var cardFoot: CGFloat = .infinity
  // The first line in view where the lines scroll, and where each page rested as it was swapped out.
  @State private var position = ScrollPosition(idType: Int.self)
  @State private var rested: [Bool: Int] = [:]
  // Where the lines that scroll are in their scroll, and the touches on their keys.
  @State private var phase = ScrollPhase.idle
  @State private var touch = KeyRowTouch()

  var body: some View {
    // The room the rail offers its keys, which their lines share.
    GeometryReader { room in
      rail(fit(height: room.size.height))
    }
    .coordinateSpace(KeyRowLayout.rowSpace)
    .disabled(!state.isEnabled)
    .opacity(state.isEnabled ? 1 : ControlLayout.disabled)
    .onPreferenceChange(ArrowsHeld.self) { arrowsHeld = $0 }
    .animation(Motion.strong(Motion.crossFade), value: arrowsHeld)
    .modifier(KeyRowPopupLayer())
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .animation(Motion.keysSwap, value: state.swapped)
    .animation(Motion.strong(Motion.crossFade), value: state.panel == nil)
    .animation(Motion.strong(Motion.crossFade), value: state.tip)
  }

  // The keys' card, its lines as `fit` stands them, and the tools' card under it.
  private func rail(_ fit: RailLines) -> some View {
    VStack(spacing: RailLayout.spacing) {
      VStack(spacing: .zero) {
        if let shown = fit.shown {
          ScrollView(.vertical) {
            lines(fit, count: cards.filled(swapped: state.swapped), waiting: waiting)
              .scrollTargetLayout()
          }
          .scrollPosition($position, anchor: .top)
          .scrollIndicators(.hidden)
          .scrollBounceBehavior(.basedOnSize)
          .scrollTargetBehavior(.viewAligned(limitBehavior: .never))
          // While the panel of the Mac's commands is open, the finger held on ⌘ here slides to a command, not the keys.
          .scrollDisabled(state.panel != nil && touch.slides)
          .onScrollPhaseChange { _, now in
            phase = now
          }
          .onChange(of: state.swapped) { was, now in
            rested[was] = position.viewID(type: Int.self) ?? .zero
            position.scrollTo(id: fit.start(after: rested[now], filled: cards.filled(swapped: now)), anchor: .top)
          }
          .frame(height: fit.line * CGFloat(shown))
        } else {
          lines(fit, count: cards.keys.count, waiting: nil)
        }
        line(cards.pinned, fit, waiting: nil)
      }
      .padding(KeyRowLayout.padding)
      .glassCard(radius: corner)
      .onGeometryChange(for: CGFloat.self) { proxy in
        proxy.frame(in: KeyRowLayout.room).maxY
      } action: { foot in
        cardFoot = foot
      }
      .overlay(alignment: side == .leading ? .bottomTrailing : .bottomLeading) {
        beside
      }
      if !cards.tools.isEmpty {
        card(cards.tools)
          .padding(KeyRowLayout.padding)
          .glassCard(radius: corner)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
  }

  private var cards: RailKeys.Cards {
    RailKeys.cards(
      left: state.left,
      middle: state.middle,
      shortcuts: state.shortcuts,
      right: state.right,
      side: side
    )
  }

  // The keys' card's first `count` lines above More's, which scroll where they don't all fit, in the columns' room
  // centred on the card, which the rail's other parts can make wider. A cell whose key changes as More swaps the pages
  // cross-fades in place. Each line is known by its place, where its scroll rests.
  private func lines(_ fit: RailLines, count: Int, waiting: KeyRowWaiting?) -> some View {
    VStack(spacing: .zero) {
      ForEach(cards.keys.indices.prefix(count), id: \.self) { index in
        line(cards.keys[index], fit, waiting: waiting)
      }
    }
    .frame(width: grid, alignment: .leading)
    .frame(maxWidth: .infinity)
  }

  // A line of the keys' card, one cell each, from the leading column, in the columns' room centred on the card.
  private func line(_ cells: [RailCell], _ fit: RailLines, waiting: KeyRowWaiting?) -> some View {
    HStack(spacing: .zero) {
      ForEach(cells.indices, id: \.self) { index in
        cell(cells[index], fit, waiting: waiting)
      }
    }
    .frame(width: grid, alignment: .leading)
    .frame(maxWidth: .infinity)
  }

  // A cell of the keys' card: its key on each page, or nothing where the shorter page leaves it empty; a key the same
  // on both stays as they swap.
  private func cell(_ cell: RailCell, _ fit: RailLines, waiting: KeyRowWaiting?) -> some View {
    ZStack {
      if cell.mine == cell.shortcut {
        if let key = cell.mine {
          self.key(key, width: square, height: fit.line, waiting: waiting)
        }
      } else {
        if let key = cell.mine {
          self.key(key, width: square, height: fit.line, waiting: waiting)
            .modifier(KeysSwapPage(shows: !state.swapped, waitsAbove: true))
        }
        if let key = cell.shortcut {
          self.key(key, width: square, height: fit.line, waiting: waiting)
            .modifier(KeysSwapPage(shows: state.swapped, waitsAbove: false))
        }
      }
    }
    .frame(width: square, height: fit.line)
  }

  // The tools' card's keys, one cell each, the card as wide as they are: both columns for two, and for one alone a
  // circle centred on the rail.
  private func card(_ keys: [KeyRowKey]) -> some View {
    HStack(spacing: .zero) {
      ForEach(keys, id: \.self) { each in
        key(each, width: square, height: square)
      }
    }
  }

  // The panel of the Mac's commands while it is open, else the row's tip while there is one: beside the keys' card,
  // toward the picture, its foot on the card's.
  @ViewBuilder private var beside: some View {
    Group {
      if let panel = state.panel {
        CommandPanelView(
          state: panel,
          width: panelWidth,
          key: scaled,
          room: cardFoot - KeyRowLayout.panelMargin,
          send: send
        )
        .fixedSize()
        .transition(panelMotion)
      } else if let tip = state.tip {
        KeyRowTipView(tip: tip) { send(tip.action) }
          .frame(width: panelWidth / 2)
          .transition(AnyTransition(OpacityTransition()))
      }
    }
    .alignmentGuide(side == .leading ? .trailing : .leading) { place in
      side == .leading ? -RailLayout.gap - RailLayout.side : place.width + RailLayout.gap + RailLayout.side
    }
  }

  // A key in a cell, `height` tall, its press waiting where `waiting` takes its touch; All Keys opens the list of every
  // key from itself.
  @ViewBuilder private func key(
    _ key: KeyRowKey,
    width: CGFloat,
    height: CGFloat,
    waiting: KeyRowWaiting? = nil
  ) -> some View {
    if let cap = state.caps([key])
      .first
    {
      face(cap, width: width, height: height, waiting: waiting)
        .modifier(AllKeysAnchor(key: key, list: state.allKeys, send: send))
        .opacity(arrowsHeld && key != .arrows ? KeyRowLayout.dimmedWhileHeld : 1)
        .modifier(KeyRowDot(shows: key == .more && state.marksMore))
    }
  }

  @ViewBuilder private func face(_ cap: KeyRowCap, width: CGFloat, height: CGFloat, waiting: KeyRowWaiting?)
    -> some View
  {
    switch cap.face {
    case .arrows:
      ArrowJoystickFace(cap: cap, width: width, height: height, lit: beat?.lit, send: send)
    case .word, .symbol, .pageArrow, .more:
      KeyRowKeyFace(cap: cap, width: width, height: height, full: square, waiting: waiting, send: send)
    }
  }

  // Where the keys of lines that scroll tell their touches, each key's its own; no line is ever cut at the edge.
  private var waiting: KeyRowWaiting {
    KeyRowWaiting(
      land: { key in
        touch.land(key, moving: phase != .idle, cut: false)
          .forEach(send)
      },
      stay: { key in
        touch.stayed(key)
          .forEach(send)
      },
      lift: { key in
        touch.lift(key, moving: phase != .idle, cut: false)
          .events
          .forEach(send)
      },
      end: { key in
        touch.end(key, panel: state.panel != nil)
          .forEach(send)
      },
      slide: { key, change in
        touch.slide(key, change)
          .forEach(send)
      }
    )
  }

  private var panelMotion: AnyTransition {
    let fade = AnyTransition(OpacityTransition())
    let anchor: UnitPoint = side == .leading ? .bottomLeading : .bottomTrailing
    return reduceMotion
      ? fade : fade.combined(with: AnyTransition(ScaleTransition(KeyRowLayout.panelScale, anchor: anchor)))
  }

  // How the keys' card's lines share the rail's room, `height` tall.
  private func fit(height: CGFloat) -> RailLines {
    KeyRowFit.rail(
      height: height,
      key: scaled,
      lines: cards.keys.count,
      pinned: !cards.pinned.isEmpty,
      tools: !cards.tools.isEmpty
    )
  }

  // A key's cell across, and a tool's height, at the person's text size.
  private var square: CGFloat {
    KeyRowFit.key(scaled)
  }

  // The columns' room across: a cell for each.
  private var grid: CGFloat {
    square * CGFloat(RailLayout.columns)
  }

  // The glass's corner, as the row's.
  private var corner: CGFloat {
    KeyRowFit.height(key: scaled) / 2
  }
}

#if DEBUG
  #Preview("On a sideways phone's left: the person's keys, the shortcut keys, a hardware keyboard, light and dark") {
    LightAndDark {
      HStack(alignment: .top, spacing: Spacing.l) {
        ForEach(
          [PreviewStates.keyRow, PreviewStates.keyRowSwapped, PreviewStates.keyRowHardware],
          id: \.right
        ) { row in
          KeyRail(state: row, side: .leading, panelWidth: 600) { _ in }
            .frame(width: RailLayout.width(key: KeyRowLayout.key), height: 360)
        }
      }
      .padding(Spacing.l)
      .background(PreviewStates.wallpaper)
    }
  }
#endif
