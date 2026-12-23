import SwiftUI

/// The keys row's keys standing down the keys' rail beside a sideways picture (``RailKeys``): one card, a key to a
/// line, which takes the rail's room, its lines sharing it where a key's height each is too much, and scrolls, whole
/// lines only, where even a row's cell each is (``KeyRowFit/rail(height:key:lines:)``). Every key takes one cell, a
/// key's height across, and presses as on the row (``KeyRowKeyFace``), except in lines that scroll, where a key's
/// press waits for the lift or the hold (``KeyRowTouch``), so a finger that scrolls them presses nothing. More, on the
/// tools' rail (``RailTools``), swaps the middle's keys for the shortcut keys in their cells, and back; lines that
/// scroll keep each page's place, and only lines with a key of the page showing are scrolled to. The row's tip grows
/// from beside the card over the picture's near side, its foot on the card's; the panel of the Mac's commands opens
/// there instead while ⌘ is held (``CommandPanelView``), its commands and ⌘'s finger told in the rail's own room. While
/// a finger holds the joystick the keys dim; while input doesn't go to the Mac they and the tip are dimmed and take no
/// touch, a finger on the card only told (``KeyRowDimmedTouch``).
struct KeyRail: View {
  let state: KeyRowState
  /// Which side of the page the rail stands on, so the panel grows toward the picture.
  let side: StageStand.Side
  /// How wide the panel of the Mac's commands is, over the picture's room.
  let panelWidth: CGFloat
  /// Whether a finger holds the arrows' joystick, on the tools' rail.
  let arrowsHeld: Bool
  let send: (KeyRowEvent) -> Void
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var scaled = KeyRowLayout.key
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // How far down the rail's room the card's foot stands, which the panel of the Mac's commands stands on.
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
      card(fit(height: room.size.height))
    }
    .coordinateSpace(KeyRowLayout.rowSpace)
    .disabled(!state.isEnabled)
    .animation(Motion.strong(Motion.crossFade), value: arrowsHeld)
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .animation(Motion.keysSwap, value: state.swapped)
    .animation(Motion.strong(Motion.crossFade), value: state.panel == nil)
    .animation(Motion.strong(Motion.crossFade), value: state.tip)
    .animation(Motion.strong(Motion.crossFade), value: state.isEnabled)
  }

  // The card, its lines as `fit` stands them.
  private func card(_ fit: RailLines) -> some View {
    VStack(spacing: .zero) {
      if let shown = fit.shown {
        ScrollView(.vertical) {
          lines(fit, count: cells.filled(swapped: state.swapped), waiting: waiting)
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
          position.scrollTo(id: fit.start(after: rested[now], filled: cells.filled(swapped: now)), anchor: .top)
        }
        .frame(height: fit.line * CGFloat(shown))
      } else {
        lines(fit, count: cells.keys.count, waiting: nil)
      }
    }
    .padding(KeyRowLayout.padding)
    .glassCard(radius: corner)
    .modifier(KeyRowDimmedTouch(send: send))
    .onGeometryChange(for: CGFloat.self) { proxy in
      proxy.frame(in: KeyRowLayout.room).maxY
    } action: { foot in
      cardFoot = foot
    }
    .overlay(alignment: side == .leading ? .bottomTrailing : .bottomLeading) {
      beside
        .opacity(state.isEnabled ? 1 : ControlLayout.disabled)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
  }

  private var cells: RailKeys.Cards {
    RailKeys.cards(left: state.left, middle: state.middle, shortcuts: state.shortcuts, right: state.right)
  }

  // The card's first `count` lines, which scroll where they don't all fit. A cell whose key changes as More swaps the
  // pages cross-fades in place. Each line is known by its place, where its scroll rests.
  private func lines(_ fit: RailLines, count: Int, waiting: KeyRowWaiting?) -> some View {
    VStack(spacing: .zero) {
      ForEach(cells.keys.indices.prefix(count), id: \.self) { index in
        RailKey(
          cell: cells.keys[index],
          state: state,
          width: square,
          height: fit.line,
          waiting: waiting,
          arrowsHeld: arrowsHeld,
          send: send
        )
      }
    }
  }

  // The panel of the Mac's commands while it is open, else the row's tip while there is one: beside the card, toward
  // the picture, its foot on the card's.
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
        NoteCard(note: tip.note, act: { send(tip.action) }, close: { send(.closeTip) })
          .frame(width: panelWidth / 2)
          .transition(AnyTransition(OpacityTransition()))
      }
    }
    .alignmentGuide(side == .leading ? .trailing : .leading) { place in
      side == .leading ? -RailLayout.gap : place.width + RailLayout.gap
    }
  }

  // Where the keys of lines that scroll tell their touches, each key's its own.
  private var waiting: KeyRowWaiting {
    KeyRowWaiting(
      land: { key in
        touch.land(key, moving: phase != .idle)
          .forEach(send)
      },
      stay: { key in
        touch.stayed(key)
          .forEach(send)
      },
      lift: { key in
        touch.lift(key, moving: phase != .idle)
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
    .keyRowPanel(from: side == .leading ? .bottomLeading : .bottomTrailing, reduceMotion: reduceMotion)
  }

  // How the card's lines share the rail's room, `height` tall.
  private func fit(height: CGFloat) -> RailLines {
    KeyRowFit.rail(height: height, key: scaled, lines: cells.keys.count)
  }

  // A key's cell across at the person's text size.
  private var square: CGFloat {
    KeyRowFit.key(scaled)
  }

  // The glass's corner, as the row's.
  private var corner: CGFloat {
    KeyRowFit.height(key: scaled) / 2
  }
}

#if DEBUG
  #Preview("On a sideways phone's left: the person's keys, the shortcut keys, a hardware keyboard, light and dark") {
    rails(on: .leading)
  }

  #Preview("On a sideways phone's right: the person's keys, the shortcut keys, a hardware keyboard, light and dark") {
    rails(on: .trailing)
  }

  @MainActor private func rails(on side: StageStand.Side) -> some View {
    LightAndDark {
      HStack(alignment: .top, spacing: Spacing.l) {
        ForEach(PreviewStates.railRows.indices, id: \.self) { index in
          KeyRail(state: PreviewStates.railRows[index], side: side, panelWidth: 600, arrowsHeld: false) { _ in }
            .frame(width: RailLayout.width(key: KeyRowLayout.key), height: 360)
        }
      }
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
