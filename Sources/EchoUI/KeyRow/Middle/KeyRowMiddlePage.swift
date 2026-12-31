import SwiftUI

/// A page of the keys row's middle where its keys don't all show, the person's keys or the shortcut keys, on the
/// middle's glass (``KeyRowMiddle``): its keys, each one cell wide as on the other cards, scroll sideways and rest on
/// whole keys, those cut at the edges fading as they scroll and its latches pinned (``KeyRowMiddleEdges``), and its
/// presses waiting (``KeyRowTouch``); it stands still under a finger that held ⌘ until the panel of the Mac's commands
/// opened, which slides to one. The person's page comes back where it rested, and slides once toward its keys waiting
/// the first time it scrolls.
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

  var body: some View {
    ScrollView(.horizontal) {
      HStack(spacing: .zero) {
        ForEach(state.caps(keys), id: \.key) { cap in
          KeyRowKeyFace(
            cap: cap,
            width: pitch,
            height: layout.key,
            panel: state.panel != nil,
            waiting: waiting,
            send: send
          )
          .anchorPreference(key: AllKeysPlace.self, value: .bounds) { cap.key == .allKeys ? $0 : nil }
        }
      }
      .scrollTargetLayout()
    }
    .scrollPosition($position, anchor: .leading)
    .scrollTargetBehavior(.viewAligned(limitBehavior: .never))
    .scrollIndicators(.hidden)
    // Its edges cut the keys (``KeyRowMiddleEdges``). Its own clip hid them all for 4 frames as the row rose with the
    // keyboard over the picture (iPhone 17 Pro's simulator, iOS 27.2).
    .scrollClipDisabled()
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
    .modifier(KeyRowMiddleEdges(keys: keys, layout: layout, state: state, offset: $offset, send: send))
    .onAppear(perform: appear)
  }

  // Where the middle's keys tell their touches, each key's its own.
  private var waiting: KeyRowWaiting {
    KeyRowWaiting(touch: $touch, phase: $phase, panel: state.panel != nil, send: send)
  }

  // A key's width in it: a cell, as on every card.
  private var pitch: CGFloat {
    layout.cell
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
    let layout = PreviewStates.phoneLayout(row)
    let room = layout.shortcutsRoom
    VStack(spacing: Spacing.l) {
      KeyRowMiddlePage(keys: layout.page(swapped: false), layout: layout, state: row, rests: true) { _ in }
        .frame(width: CGFloat(layout.whole) * layout.cell)
      KeyRowMiddlePage(keys: layout.scrollingShortcuts, layout: room, state: row, rests: false) { _ in }
        .frame(width: CGFloat(room.whole) * room.cell)
    }
    .sampleOver(PreviewStates.wallpaper)
  }
#endif
