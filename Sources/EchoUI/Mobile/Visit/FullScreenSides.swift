import SwiftUI

/// What a finger slid in from the sides of a picture in full screen brings, over the Mac: either side its own
/// (``FullScreenSide``), at the height of the thumb that brought it (``ThumbPlace``), and in the middle the note that
/// says how it works, the first time, or a tip about the keys. With nothing brought in only a handle stands at each
/// side (``FullScreenHandle``). Both sides stand as full screen begins, so the person sees what is there, coming in
/// from the edges once the picture all but fills the glass (``Motion/sidesArrive``). The sides go as the Mac is
/// touched, or as the person chose once nothing on them is used for a while, but not while a key is held or anything of
/// theirs is open (``KeyRowState/isAtRest``), and never by themselves under VoiceOver and Increase Contrast, where they
/// stand from the start. VoiceOver's escape leaves full screen.
struct FullScreenSides: View {
  let state: FullScreenSidesState
  /// The keys; nil while none stand at the sides, as while the person watches, or Echo's keyboard has them on it.
  let keys: KeyRowState?
  /// The button of the Mac's windows; nil while the Mac doesn't name them.
  let windows: WindowsButtonState?
  /// What stands at the thumb while the person watches a Mac they may control; nil otherwise.
  let watching: WatchingBarState?
  /// What the sides keep clear of on the glass (``FullScreenLayout/clear(_:insets:foot:)``).
  let clear: EdgeInsets
  /// How wide the glass is.
  let width: CGFloat
  let send: (MobileEvent) -> Void
  /// The while nothing is used before the sides go.
  var wait = Wait.railRest()
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var key = KeyRowLayout.key
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
  @Environment(\.accessibilitySwitchControlEnabled) private var switchControl
  @Environment(\.colorSchemeContrast) private var contrast
  // The keys fingers hold and what was used at the sides, which their rest alone reads.
  @State private var touches = RailUse()
  // Whether the picture had the time to fill the glass, so the sides may stand.
  @State private var hasArrived = false

  var body: some View {
    ZStack {
      HStack(spacing: .zero) {
        handle(.leading)
        Spacer(minLength: .zero)
        handle(.trailing)
      }
      HStack(spacing: .zero) {
        side(.leading)
        Spacer(minLength: .zero)
        side(.trailing)
      }
      note
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    // Unseen, not only past the edges, which aren't the glass's while the page is still scaled.
    .opacity(hasArrived ? 1 : 0)
    .onAppear {
      withAnimation(reduceMotion ? nil : Motion.sidesArrive) {
        hasArrived = true
      }
    }
    .modifier(KeysSettle(watching: watching != nil, talks: keys?.talk != nil))
    .environment(\.keysHome, .rail)
    // Over both sides and the picture between them, so a key's callout and the arrows' dial stand toward the picture.
    .modifier(KeyRowPopupLayer(onRail: true))
    .coordinateSpace(KeyRowLayout.room)
    .padding(clear)
    .accessibilityElement(children: .contain)
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .animation(Motion.strong(Motion.crossFade), value: state.note)
    // A talk sends the other side and the handles away and its words come beside its keys, as one move.
    .animation(reduceMotion ? Motion.reduced : Motion.sideIn, value: keys?.talk == nil)
    .accessibilityAction(.escape) { send(.main(.toggleFullScreen)) }
    .onChange(of: stays, initial: true) { _, stays in
      send(.fullScreen(.stays(stays)))
    }
    .task(id: Turn(may: rests, uses: touches.uses)) {
      if rests, await wait.lasts() {
        slowly(.fullScreen(.rested))
      }
    }
  }

  @ViewBuilder
  private func handle(_ side: StageStand.Side) -> some View {
    if let name = state.handles[side] {
      ThumbPlace {
        FullScreenHandle(side: side, name: name, isOut: state[side]?.isOut == true, travel: travel(side)) {
          send(.fullScreen(.brought(side)))
        }
      }
      // Nearer the glass's edge than what comes in, and as clear of a camera there.
      .offset(x: -side.inward * (FullScreenLayout.edge - FullScreenLayout.handleEdge))
    }
  }

  @ViewBuilder
  private func side(_ side: StageStand.Side) -> some View {
    if let shown = state[side] {
      ThumbPlace {
        FullScreenSide(
          state: shown,
          side: side,
          exit: state.exit,
          keys: keys,
          windows: windows,
          watching: watching,
          panelWidth: panelWidth,
          use: use,
          press: used
        )
      }
      // The keys' card stands at the thumb by the page that shows.
      .animation(Motion.keysSwap, value: keys?.swapped)
      .modifier(FullScreenSlide(side: side, isOut: shown.isOut && hasArrived, travel: travel(side)))
    }
  }

  @ViewBuilder private var note: some View {
    if let note = state.note {
      NoteCard(
        note: note.card,
        width: FullScreenLayout.noteWidth,
        act: { slowly(note.act) },
        close: { slowly(note.close) }
      )
      .padding(.horizontal, rail + RailLayout.gap)
      .transition(.opacity)
    }
  }

  // The sides go slowly where nobody waits for them to, so the way they go is seen.
  private func slowly(_ event: MobileEvent) {
    withAnimation(reduceMotion ? Motion.reduced : Motion.sidesRest) {
      send(event)
    }
  }

  // Whether the sides stand for good: for a person whose fingers may never slide them in, or see them go.
  private var stays: Bool {
    voiceOver || switchControl || contrast == .increased
  }

  // Whether the sides may go by themselves now.
  private var rests: Bool {
    let stands = state.leading?.isOut == true || state.trailing?.isOut == true
    return state.rests && stands && !stays && touches.held.isEmpty && keys?.isAtRest != false
  }

  // Something at the sides was used: sent first, so nothing here is ahead of a key.
  private func use(_ event: MobileEvent) {
    send(event)
    touches.uses += 1
  }

  // A key was used: held from its landing to its lift, which keeps the sides in and starts their wait anew.
  private func used(_ event: KeyRowEvent) {
    send(.keys(event))
    switch event {
    case .press(let key), .landed(let key): touches.held.insert(key)
    case .lift(let key), .cancel(let key): touches.held.remove(key)
    case .activate, .showCommands: touches.uses += 1
    default: break
    }
  }

  private var rail: CGFloat {
    RailLayout.width(key: key)
  }

  // Far enough that the side is past the glass's edge from where it stands in from it.
  private func travel(_ side: StageStand.Side) -> CGFloat {
    let inset =
      switch side {
      case .leading: clear.leading
      case .trailing: clear.trailing
      }
    return rail + inset + FullScreenLayout.beyond
  }

  private var panelWidth: CGFloat {
    let between = width - clear.leading - clear.trailing
    return min(FullScreenLayout.panelWidth, between - (rail + RailLayout.gap) * 2)
  }

  // What starts the wait anew.
  private struct Turn: Equatable {
    let may: Bool
    let uses: Int
  }
}

#if DEBUG
  #Preview("The first time, over a Mac; light and dark") {
    LightAndDark {
      FullScreenSides(
        state: PreviewStates.fullScreenFirst,
        keys: PreviewStates.keyRow,
        windows: nil,
        watching: nil,
        clear: EdgeInsets(),
        width: PreviewStates.phoneWidth
      ) { _ in }
      .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth * 2)
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
