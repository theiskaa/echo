import SwiftUI

/// A page of the keys row's middle where its keys don't all show, the person's keys or the shortcut keys, on the
/// middle's glass (``KeyRowMiddle``): its keys, each one cell wide as on the other cards, scroll sideways and rest on
/// whole keys, its cut keys faded, its latches pinned (``KeyRowPins``) and its presses waiting (``KeyRowTouch``); it
/// stands still under a finger that held ⌘ until the panel of the Mac's commands opened, which slides to one. The
/// person's page comes back where it rested, and slides once toward its keys waiting the first time it scrolls.
struct KeyRowMiddlePage: View {
  /// Its keys, in order.
  let keys: [KeyRowKey]
  let layout: KeyRowFit.Layout
  let state: KeyRowState
  /// Whether it is the person's page, whose rest is kept and which slides once as it first scrolls.
  let rests: Bool
  let send: (KeyRowEvent) -> Void
  @State private var position = ScrollPosition(idType: KeyRowKey.self)
  @State private var offset: CGFloat = 0
  @State private var phase = ScrollPhase.idle
  @State private var touch = KeyRowTouch()
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
  @Environment(\.colorSchemeContrast) private var contrast

  var body: some View {
    ScrollView(.horizontal) {
      HStack(spacing: .zero) {
        ForEach(state.caps(keys), id: \.key) { cap in
          KeyRowKeyFace(
            cap: cap,
            width: pitch,
            height: layout.key,
            waiting: waiting,
            send: send
          )
          .modifier(AllKeysAnchor(key: cap.key, list: state.allKeys, send: send))
        }
      }
      .scrollTargetLayout()
    }
    .scrollPosition($position, anchor: .leading)
    .scrollTargetBehavior(.viewAligned(limitBehavior: .never))
    .scrollIndicators(.hidden)
    // While the panel of the Mac's commands is open, the finger held on ⌘ here slides to a command, not the keys.
    .scrollDisabled(state.panel != nil && touch.slides)
    .onScrollGeometryChange(for: CGFloat.self) { geometry in
      geometry.contentOffset.x
    } action: { _, now in
      offset = now
    }
    .onScrollPhaseChange { _, now in
      phase = now
      if now == .idle, rests {
        send(.middleStart(position.viewID(type: KeyRowKey.self)))
      }
    }
    .mask { mask }
    .overlay { marks }
    .onAppear(perform: appear)
  }

  // Where the middle's keys tell their touches, each key's its own.
  private var waiting: KeyRowWaiting {
    KeyRowWaiting(
      land: { key in
        touch.land(key, moving: phase != .idle, cut: isCut(key))
          .forEach(send)
      },
      stay: { key in
        touch.stayed(key)
          .forEach(send)
      },
      lift: { key in
        let (events, reveal) = touch.lift(key, moving: phase != .idle, cut: isCut(key))
        events.forEach(send)
        if let reveal {
          bringIntoView(reveal)
        }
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

  // Whether a key shows only in part, cut at an edge.
  private func isCut(_ key: KeyRowKey) -> Bool {
    !cut.isWhole(keys.firstIndex(of: key) ?? .zero)
  }

  // What shows over the keys at the edges: the pins, and under Increase Contrast the chevrons in the cut's room.
  private var marks: some View {
    HStack(spacing: .zero) {
      pinned(pins.leading, dotted: pins.more && pins.trailing.isEmpty)
      chevron(KeyRowSymbols.moreBefore, room: leadingCut)
      Spacer(minLength: .zero)
      chevron(KeyRowSymbols.moreAfter, room: trailingCut)
      pinned(pins.trailing.reversed(), dotted: pins.more && !pins.trailing.isEmpty)
    }
  }

  private func pinned(_ keys: [KeyRowKey], dotted: Bool) -> some View {
    HStack(spacing: .zero) {
      ForEach(state.caps(keys), id: \.key) { cap in
        KeyRowKeyFace(cap: cap, width: pitch, height: layout.key, send: send)
          .modifier(KeyRowDot(shows: dotted && cap.key == keys.last))
          // The key reads once, where it stands in the middle.
          .accessibilityHidden(true)
      }
    }
  }

  @ViewBuilder private func chevron(_ symbol: String, room: CGFloat) -> some View {
    if contrast == .increased, room > .zero {
      Image(systemName: symbol)
        .font(Typography.rowEdgeMark)
        .foregroundStyle(.secondary)
        .frame(width: room)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
  }

  // The keys shown under the mask: none under a pin, each cut key fading to its edge or, under Increase Contrast,
  // left out.
  private var mask: some View {
    HStack(spacing: .zero) {
      Color.clear
        .frame(width: CGFloat(pins.leading.count) * pitch)
      edge(leadingCut, from: .leading)
      Color.black
      edge(trailingCut, from: .trailing)
      Color.clear
        .frame(width: CGFloat(pins.trailing.count) * pitch)
    }
  }

  @ViewBuilder private func edge(_ room: CGFloat, from end: UnitPoint) -> some View {
    if contrast == .increased {
      Color.clear
        .frame(width: room)
    } else {
      LinearGradient(
        stops: [
          Gradient.Stop(color: .clear, location: .zero),
          Gradient.Stop(color: .black, location: min(KeyRowLayout.fade / max(room, 1), 1)),
        ],
        startPoint: end,
        endPoint: end == .leading ? .trailing : .leading
      )
      .frame(width: room)
    }
  }

  // The cut keys' room at each edge, none where a pin stands over it.
  private var leadingCut: CGFloat {
    pins.leading.isEmpty ? cut.leading : .zero
  }

  private var trailingCut: CGFloat {
    pins.trailing.isEmpty ? cut.trailing : .zero
  }

  private var cut: KeyRowCut {
    KeyRowCut(count: keys.count, key: pitch, offset: offset, view: view)
  }

  private var pins: KeyRowPins {
    KeyRowPins.of(
      keys,
      latches: state.latches,
      key: pitch,
      offset: offset,
      view: view,
      whole: layout.whole
    )
  }

  private var view: CGFloat {
    (CGFloat(layout.whole) + layout.cut) * pitch
  }

  // A key's width in it: a cell, as on every card.
  private var pitch: CGFloat {
    layout.cell
  }

  // A key cut at an edge comes whole into view: one after the part in view becomes its last whole key, one before
  // becomes its first.
  private func bringIntoView(_ key: KeyRowKey) {
    guard let index = keys.firstIndex(of: key) else {
      return
    }
    let first = cut.isAfter(index) ? max(index - layout.whole + 1, .zero) : index
    withAnimation(reduceMotion ? nil : Motion.strong(Motion.crossFade)) {
      position.scrollTo(id: keys[first], anchor: .leading)
    }
  }

  // The person's page back where it rested; or, at its start, the first time it scrolls, its slide one key toward the
  // keys waiting and back, or the tip in its place with Reduce Motion; nothing while VoiceOver runs. The shortcut keys
  // start at their start.
  private func appear() {
    guard rests else {
      return
    }
    if let start = state.middleStart {
      position.scrollTo(id: start, anchor: .leading)
      return
    }
    guard state.nudges, !voiceOver else {
      return
    }
    guard !reduceMotion else {
      send(.nudged(slid: false))
      return
    }
    withAnimation(Motion.nudge.delay(Motion.nudgeDelay)) {
      position.scrollTo(x: pitch)
    } completion: {
      withAnimation(Motion.nudge) {
        position.scrollTo(x: .zero)
      } completion: {
        send(.nudged(slid: true))
      }
    }
  }
}

#if DEBUG
  #Preview("A phone's own keys with ⌃ pinned at their edge, and its shortcut keys") {
    let row = PreviewStates.keyRowPinned
    let layout = KeyRowFit.layout(
      width: PreviewStates.phoneWidth,
      key: KeyRowLayout.key,
      left: row.left,
      middle: row.middle,
      right: row.right,
      shortcuts: row.shortcuts
    )
    let room = layout.shortcutsRoom
    VStack(spacing: Spacing.l) {
      KeyRowMiddlePage(keys: layout.page(swapped: false), layout: layout, state: row, rests: true) { _ in }
        .frame(width: (CGFloat(layout.whole) + layout.cut) * layout.cell)
      KeyRowMiddlePage(keys: layout.scrollingShortcuts, layout: room, state: row, rests: false) { _ in }
        .frame(width: (CGFloat(room.whole) + room.cut) * room.cell)
    }
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }
#endif
