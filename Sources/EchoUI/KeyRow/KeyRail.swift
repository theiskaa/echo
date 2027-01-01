import SwiftUI

/// The keys row's keys standing down the keys' rail beside a sideways picture (``RailKeys``): one card, a key to a
/// line, which takes the rail's room, its lines sharing it where a key's height each is too much, and scrolls, whole
/// lines only, where even a row's cell each is (``KeyRowFit/rail(height:key:lines:)``). It is as tall as the page that
/// shows (``RailLines/card(filled:)``). Every key takes one cell, a key's height across, and presses as on the row
/// (``KeyRowKeyFace``), except in lines that scroll, where a key's press waits for the lift or the hold
/// (``KeyRowTouch``), so a finger that scrolls them presses nothing. More, on the tools' rail (``RailTools``), swaps
/// the middle's keys for the shortcut keys in their cells, and back; lines that scroll keep each page's place, and
/// only lines with a key of the page showing are scrolled to. The row's tip stands beside the card over the picture's
/// near side, clear of the files card's place at the picture's foot (``RailLayout/tipRaise(card:files:)``); the panel
/// of the Mac's commands opens there instead while ⌘ is held (``CommandPanelView``), its foot on the card's, its
/// commands and ⌘'s finger told in the room of what holds the rail (``KeyRowLayout/rowSpace``), as the card of the
/// Mac's windows does (``WindowCard``), and what the person says stands there while they talk to type, with the meter
/// on the card in the keys' place (``TalkMeter``). Beside a sideways picture the windows lie along the whole of its
/// foot, and all three stand as far over that foot as the files card. While input doesn't go to the Mac they and the
/// tip are dimmed and take no touch, a finger on the card only told (``KeyRowDimmedTouch``).
struct KeyRail: View {
  let state: KeyRowState
  /// Which side of the page the rail stands on, so the panel grows toward the picture.
  let side: StageStand.Side
  /// How wide the panel of the Mac's commands is, over the picture's room.
  let panelWidth: CGFloat
  /// The picture's room in the rails', along whose foot the card of the Mac's windows lies; nil in full screen, where
  /// it stands beside the keys.
  var picture: CGRect?
  /// How far down the rails' room the files card's place at the picture's foot begins, which the tip ends over; nil
  /// while that place is at the picture's top.
  let filesTop: CGFloat?
  let send: (KeyRowEvent) -> Void
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var scaled = KeyRowLayout.key
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dynamicTypeSize) private var typeSize
  // The first line in view where the lines scroll, and where each page rested as it was swapped out.
  @State private var position = ScrollPosition(idType: Int.self)
  @State private var rested: [Bool: Int] = [:]
  // Where the lines that scroll are in their scroll, and the touches on their keys.
  @State private var phase = ScrollPhase.idle
  @State private var touch = KeyRowTouch()

  var body: some View {
    // The room the rail offers its keys, which their lines share.
    GeometryReader { room in
      let top = room.frame(in: KeyRowLayout.room).minY
      card(
        fit(height: room.size.height),
        top: top,
        foot: top + (room.bounds(of: KeyRowLayout.room)?.maxY ?? room.size.height)
      )
    }
    .disabled(!state.isEnabled)
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .animation(Motion.keysSwap, value: state.swapped)
    .animation(Motion.windowCard, value: state.panel == nil && state.windows == nil)
    .animation(Motion.strong(Motion.crossFade), value: state.talk == nil)
    .animation(Motion.strong(Motion.crossFade), value: state.tip)
    .animation(Motion.strong(Motion.crossFade), value: filesTop)
    .animation(Motion.strong(Motion.crossFade), value: state.isEnabled)
  }

  // The card, its lines as `fit` stands them, from `top` down the rails' room, which ends at `foot`: as tall as the
  // page that shows, growing as More swaps in a longer one.
  private func card(_ fit: RailLines, top: CGFloat, foot: CGFloat) -> some View {
    VStack(spacing: .zero) {
      if let shown = fit.shown {
        ScrollView(.vertical) {
          lines(fit, count: filled, waiting: waiting)
            .scrollTargetLayout()
        }
        .scrollPosition($position, anchor: .top)
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .scrollTargetBehavior(.viewAligned(limitBehavior: .never))
        .modifier(RailEdges(count: filled, line: fit.line))
        // While the panel of the Mac's commands is open, the finger held on ⌘ here slides to a command, not the keys.
        .scrollDisabled(state.panel != nil && touch.slides)
        .onScrollPhaseChange { _, now in
          phase = now
        }
        .onChange(of: state.swapped) { was, now in
          rested[was] = position.viewID(type: Int.self) ?? .zero
          position.scrollTo(id: fit.start(after: rested[now], filled: cells.filled(swapped: now)), anchor: .top)
        }
        .frame(height: fit.line * CGFloat(min(shown, filled)))
      } else {
        lines(fit, count: filled, waiting: nil)
      }
    }
    .padding(KeyRowLayout.padding)
    .modifier(TalkCard(talk: state.talk, place: nil, radius: corner) { _ in TalkMeter(axis: .vertical) })
    .modifier(KeyRowDimmedTouch(send: send))
    .overlay(alignment: side == .leading ? .bottomTrailing : .bottomLeading) {
      beside(card: top + fit.card(filled: filled), room: foot - KeyRowLayout.panelMargin)
        .opacity(state.isEnabled ? 1 : ControlLayout.disabled)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
  }

  // Where the rail is from what stands beside it.
  private var edge: Edge {
    side == .leading ? .leading : .trailing
  }

  private var cells: RailKeys.Cards {
    RailKeys.cards(state.cards)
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
          send: send
        )
      }
    }
  }

  // How many of the card's lines hold a key of the page that shows.
  private var filled: Int {
    cells.filled(swapped: state.swapped)
  }

  // The panel of the Mac's commands, the card of its windows, what the person says as they talk, or the row's tip,
  // whichever shows: beside the card, toward the picture, its foot as far over the picture's as the files card's, or in
  // full screen on the card's, which is `card` down the rails' room, but where it is taller than the room over that, as
  // beside a card of few keys: it then goes on down under it, within `room`. The tip's foot is over the files card's
  // place.
  private func beside(card: CGFloat, room: CGFloat) -> some View {
    // How much of the rails' room is over the card's foot, for what stands on it.
    let over = card - KeyRowLayout.panelMargin
    let inset = picture == nil ? .zero : CornerCardLayout.inset
    let line = picture.map { $0.maxY - inset - KeyRowLayout.panelMargin } ?? over
    let tallest = picture == nil ? room : line
    let commands = min(panelWidth, WindowCardLayout.widest)
    let across = picture.map { $0.width - inset * 2 } ?? commands
    let stands: HorizontalAlignment = side == .leading ? .leading : .trailing
    return Group {
      if state.panel != nil || state.windows != nil {
        let gap = RailLayout.gap + inset
        let sliding = DrawerSliding(keys: edge, gap: gap)
        DrawerRoom(height: max(room, over), foot: line, side: stands) {
          ZStack {
            if let windows = state.windows {
              WindowCard(
                state: windows,
                width: across,
                key: scaled,
                room: min(tallest, WindowCardLayout.tallest),
                lying: picture.map { $0.height / 2 - inset },
                send: send
              )
              .modifier(sliding)
              .transition(Motion.cardSwap(still: reduceMotion))
            } else if let panel = state.panel {
              CommandPanelView(
                state: panel,
                width: commands,
                key: scaled,
                room: tallest,
                send: send
              )
              .modifier(sliding)
              .transition(Motion.cardSwap(still: reduceMotion))
            }
          }
          .modifier(DrawerCard(keys: edge, gap: gap, showsWindows: state.windows != nil))
        }
        .frame(width: max(panelWidth, across))
        .padding(Edge.Set(edge), inset)
        .transition(KeysDrawer(keys: edge, gap: RailLayout.gap, reduceMotion: reduceMotion))
      }
      if let talk = state.talk {
        DrawerRoom(height: max(room, over), foot: line, side: stands) {
          TalkTranscript(
            talk: talk,
            look: .card(lines: TalkLayout.lines(in: tallest, at: typeSize, words: talk.size)),
            send: send
          )
        }
        .frame(width: min(panelWidth, TalkLayout.cardWidth))
        .padding(Edge.Set(edge), inset)
        .transition(Motion.talkWords)
      }
      if let tip = state.rowTip {
        VStack(spacing: .zero) {
          NoteCard(note: tip.note, act: { send(tip.action) }, close: { send(.closeTip) })
            .layoutPriority(1)
          // Gives way where the tip would rise past the rails' top.
          Spacer(minLength: .zero)
            .frame(maxHeight: RailLayout.tipRaise(card: card, files: filesTop))
        }
        .frame(width: RailLayout.tipWidth(panel: panelWidth, key: scaled), height: over, alignment: .bottom)
        .transition(AnyTransition(OpacityTransition()))
      }
    }
    // On all of them at once: on one alone inside the group the overlay never asks for it.
    .alignmentGuide(.bottom) { min($0.height, over) }
    .alignmentGuide(side == .leading ? .trailing : .leading) { place in
      side == .leading ? -RailLayout.gap : place.width + RailLayout.gap
    }
  }

  // Where the keys of lines that scroll tell their touches, each key's its own.
  private var waiting: KeyRowWaiting {
    KeyRowWaiting(touch: $touch, phase: $phase, panel: state.panel != nil, send: send)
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
          KeyRail(
            state: PreviewStates.railRows[index],
            side: side,
            panelWidth: 600,
            filesTop: 300
          ) { _ in }
          .coordinateSpace(KeyRowLayout.rowSpace)
          .coordinateSpace(KeyRowLayout.room)
          .frame(width: RailLayout.width(key: KeyRowLayout.key), height: 360)
        }
      }
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
