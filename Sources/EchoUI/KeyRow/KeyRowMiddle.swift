import SwiftUI

/// The middle of the keys row where its keys don't fit: a card of the side cards' glass, as wide as its whole keys and
/// part of the next, whose keys scroll sideways and rest on whole keys. A key cut at an edge fades from its inner side
/// to none at the edge, on the keys and never the glass, so its ends stay round; under Increase Contrast it isn't drawn
/// and a small chevron stands in its room. A modifier held for the next key or locked that is out of view pins to the
/// edge on its side (``KeyRowPins``), on a cell of its own, the keys under it masked out. Its keys press as the finger
/// lifts or once it has stayed (``KeyRowTouch``), and a tap on the cut key brings it into view; while one of its keys
/// is held down, it doesn't scroll. Where it rests is told as it comes to rest, and kept across the row hiding and
/// showing. The first time it scrolls, it slides one key toward the keys waiting and back, or with Reduce Motion says
/// so in a tip, but never while VoiceOver runs, whose people move through its keys another way, each scrolled into
/// view.
struct KeyRowMiddle: View {
  let layout: KeyRowFit.Layout
  let state: KeyRowState
  /// A key's width and height.
  let side: CGFloat
  /// The glass's corner.
  let corner: CGFloat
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
        ForEach(state.caps(layout.middle), id: \.key) { cap in
          KeyRowKeyFace(cap: cap, side: side, haptics: state.haptics, waiting: waiting, send: send)
        }
      }
      .scrollTargetLayout()
    }
    .scrollPosition($position, anchor: .leading)
    .scrollTargetBehavior(.viewAligned(limitBehavior: .never))
    .scrollIndicators(.hidden)
    .scrollDisabled(holds)
    .onScrollGeometryChange(for: CGFloat.self) { geometry in
      geometry.contentOffset.x
    } action: { _, now in
      offset = now
    }
    .onScrollPhaseChange { _, now in
      phase = now
      if now == .idle {
        send(.rest(position.viewID(type: KeyRowKey.self)))
      }
    }
    .mask { mask }
    .overlay { marks }
    .frame(width: view)
    .padding(KeyRowLayout.padding)
    .glassCard(radius: corner)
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
        touch.end(key)
          .forEach(send)
      }
    )
  }

  // Whether a key shows only in part, cut at an edge.
  private func isCut(_ key: KeyRowKey) -> Bool {
    !cut.isWhole(layout.middle.firstIndex(of: key) ?? .zero)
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
        KeyRowKeyFace(cap: cap, side: side, haptics: state.haptics, send: send)
          .overlay(alignment: .topTrailing) {
            if dotted, cap.key == keys.last {
              Circle()
                .fill(Color.accentColor)
                .frame(width: KeyRowLayout.moreDot, height: KeyRowLayout.moreDot)
                .padding(KeyRowLayout.moreDotInset)
            }
          }
          // The key reads once, where it stands in the middle.
          .accessibilityHidden(true)
      }
    }
  }

  @ViewBuilder private func chevron(_ symbol: String, room: CGFloat) -> some View {
    if contrast == .increased, room > .zero {
      Image(systemName: symbol)
        .font(Typography.rowKeyWord)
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
        .frame(width: CGFloat(pins.leading.count) * side)
      edge(leadingCut, from: .leading)
      Color.black
      edge(trailingCut, from: .trailing)
      Color.clear
        .frame(width: CGFloat(pins.trailing.count) * side)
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
    KeyRowCut(count: layout.middle.count, key: side, offset: offset, view: view)
  }

  private var pins: KeyRowPins {
    KeyRowPins.of(
      layout.middle,
      latches: state.latches,
      key: side,
      offset: offset,
      view: view,
      whole: layout.whole
    )
  }

  // Whether one of its keys is down under a finger, when it doesn't scroll.
  private var holds: Bool {
    let held = state.caps(layout.middle)
      .contains { $0.latch == .held }
    return touch.holds || held
  }

  private var view: CGFloat {
    (CGFloat(layout.whole) + layout.cut) * side
  }

  // A key cut at an edge comes whole into view: one after the part in view becomes its last whole key, one before
  // becomes its first.
  private func bringIntoView(_ key: KeyRowKey) {
    guard let index = layout.middle.firstIndex(of: key) else {
      return
    }
    let first = cut.isAfter(index) ? max(index - layout.whole + 1, .zero) : index
    withAnimation(reduceMotion ? nil : Motion.strong(Motion.crossFade)) {
      position.scrollTo(id: layout.middle[first], anchor: .leading)
    }
  }

  // Back where it rested; or, at its start, the first time it scrolls, its slide one key toward the keys waiting and
  // back, or the tip in its place with Reduce Motion; nothing while VoiceOver runs.
  private func appear() {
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
      position.scrollTo(x: side)
    } completion: {
      withAnimation(Motion.nudge) {
        position.scrollTo(x: .zero)
      } completion: {
        send(.nudged(slid: true))
      }
    }
  }
}
