import SwiftUI

/// What stands at the two sides of a picture in full screen, over the Mac: each side its own (``FullScreenSide``), both
/// from one height, by the thumb (``ThumbPlace``), and in the middle the note that says how it works, the first time,
/// or a tip about the keys. A finger slid in from either side brings both, as a tap on the one small handle does, which
/// alone stands there while they are away (``FullScreenHandle``). Both sides stand as full screen begins, so the person
/// sees what is there, coming in from the edges once the picture all but fills the glass (``Motion/sidesArrive``). The
/// sides go as the Mac is touched, or as the person chose once nothing on them is used for a while, but not while a key
/// is held or anything of theirs is open (``KeyRowState/isAtRest``), and never by themselves under VoiceOver and
/// Increase Contrast, where they stand from the start. While the person talks to type, the card of what they say
/// stands alone (``FullScreenTalk``). VoiceOver's escape leaves full screen.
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
  /// How much of the foot over that the strip of typed text takes, which what stands in the middle stands over.
  let strip: CGFloat
  /// Whether the strip stands between the sides, which then need no room for it.
  let stripBetween: Bool
  /// How wide what opens beside the keys may be.
  let panelWidth: CGFloat
  let send: (MobileEvent) -> Void
  /// The while nothing is used before the sides go.
  var wait = Wait.railRest()
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var key = KeyRowLayout.key
  @Environment(\.fullScreenPull) private var pull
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
      if let handle = state.handle {
        self.handle(handle)
      }
      ThumbPlace(foot: sidesFoot) {
        side(.leading)
          .frame(maxWidth: .infinity, alignment: .leading)
        side(.trailing)
          .frame(maxWidth: .infinity, alignment: .trailing)
      }
      // The keys' card stands at the thumb by the page that shows.
      .animation(Motion.keysSwap, value: keys?.swapped)
      if let card = state.talk, let talk = keys?.talk {
        // Down to the foot, as the strip is out of sight while the person talks.
        FullScreenTalk(talk: talk, card: card, leave: { send(.fullScreen(.talk($0))) }, send: used)
      }
      // The note's own fade reaches it alone: the sides that go with it go on their own, slower curve.
      ZStack {
        note
          .padding(.bottom, strip)
      }
      .animation(Motion.strong(Motion.crossFade), value: state.note)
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
    .environment(\.onPicture, true)
    // Over both sides and the picture between them, so a key's callout and the arrows' dial stand toward the picture.
    .modifier(KeyRowPopupLayer(onRail: true))
    // One for both sides, as ⌘ may be at the one and the panel it opens stands beside the other.
    .coordinateSpace(KeyRowLayout.rowSpace)
    .coordinateSpace(KeyRowLayout.room)
    .padding(clear)
    .accessibilityElement(children: .contain)
    .dynamicTypeSize(...KeyRowLayout.largestText)
    // A talk sends both sides and the handle away as its card comes, as one move.
    .animation(reduceMotion ? Motion.reduced : Motion.sideIn, value: keys?.talk == nil)
    .accessibilityAction(.escape) { send(.main(.toggleFullScreen)) }
    .onChange(of: reach, initial: true) { _, reach in
      pull?.reach = reach
    }
    .onChange(of: stays, initial: true) { _, stays in
      send(.fullScreen(.stays(stays)))
    }
    .task(id: Turn(may: rests, uses: touches.uses)) {
      if rests, await wait.lasts() {
        slowly(.fullScreen(.rested))
      }
    }
  }

  private func handle(_ handle: FullScreenSidesState.Handle) -> some View {
    ThumbPlace(foot: sidesFoot) {
      FullScreenHandle(side: handle.side, name: handle.name, isOut: state.isOut, travel: travel) {
        send(.fullScreen(.brought))
      }
    }
    // Nearer the glass's edge than what comes in, and as clear of a camera there.
    .offset(x: -handle.side.inward * (FullScreenLayout.edge - FullScreenLayout.handleEdge))
    .frame(maxWidth: .infinity, alignment: handle.side == .leading ? .leading : .trailing)
  }

  @ViewBuilder
  private func side(_ side: StageStand.Side) -> some View {
    if let shown = state[side] {
      FullScreenSide(
        state: shown,
        side: side,
        exit: state.exit,
        keys: resting,
        windows: windows,
        watching: watching,
        panelWidth: panelWidth,
        use: use,
        press: used
      )
      .modifier(FullScreenSlide(side: side, isOut: shown.isOut && hasArrived, travel: travel))
      .transition(PlaceSwap())
    }
  }

  // In the middle, or on a Duo half open in the middle of the half its other notes stand in: past a fold down the
  // glass, above one across it.
  @ViewBuilder private var note: some View {
    if let note = state.note {
      GeometryReader { room in
        let corner = CGPoint(x: room.size.width, y: .zero)
        let part = FoldSide.part(at: corner, of: room.size, folds: room.reserved(divisionsOnly: true))
        NoteCard(
          note: note.card,
          width: FullScreenLayout.noteWidth,
          act: { slowly(note.act) },
          close: { slowly(note.close) }
        )
        .padding(.horizontal, rail + RailLayout.gap)
        .frame(width: part.width, height: part.height)
        .offset(x: part.minX, y: part.minY)
      }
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
    state.rests && state.isOut && !stays && touches.held.isEmpty && keys?.isAtRest != false
  }

  // Something at the sides was used: sent first, so nothing here is ahead of a key.
  private func use(_ event: MobileEvent) {
    send(event)
    touches.uses += 1
  }

  // A key was used: held from its landing to its lift, which keeps the sides in and starts their wait anew.
  private func used(_ event: KeyRowEvent) {
    send(.keys(event))
    touches.note(event)
  }

  // The keys as the sides have them, which are on their way out as a talk begins and stay as they are.
  private var resting: KeyRowState? {
    var keys = keys
    keys?.talk = nil
    return keys
  }

  private var sidesFoot: CGFloat {
    stripBetween ? .zero : strip
  }

  private var rail: CGFloat {
    RailLayout.width(key: key)
  }

  // How far in from the glass's edge each side reaches.
  private var reach: [StageStand.Side: CGFloat] {
    [.leading: clear.leading + rail, .trailing: clear.trailing + rail]
  }

  private var travel: CGFloat {
    FullScreenLayout.travel(reach)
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
        strip: .zero,
        stripBetween: false,
        panelWidth: PreviewStates.phoneWidth / 2
      ) { _ in }
      .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth * 2)
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
