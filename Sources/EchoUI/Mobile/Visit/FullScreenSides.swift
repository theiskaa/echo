import SwiftUI

/// What a finger slid in from the sides of a picture in full screen brings, over the Mac: either side its own
/// (``FullScreenSide``), at the height of the thumb that brought it (``ThumbPlace``), and in the middle the note that
/// says how it works, the first time, or a tip about the keys. With nothing brought in it draws nothing. The sides go
/// as the Mac is touched, or as the person chose once nothing on them is used for a while, but not while a key is held
/// or anything of theirs is open (``KeyRowState/isAtRest``), and never by themselves under VoiceOver and Increase
/// Contrast, where they stand from the start. VoiceOver's escape leaves full screen.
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

  var body: some View {
    ZStack {
      HStack(spacing: .zero) {
        side(.leading)
        Spacer(minLength: .zero)
        side(.trailing)
      }
      note
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .modifier(KeysSettle(watching: watching != nil, talks: keys?.talk != nil))
    .environment(\.keysHome, .rail)
    // Over both sides and the picture between them, so a key's callout and the arrows' dial stand toward the picture.
    .modifier(KeyRowPopupLayer(onRail: true))
    .coordinateSpace(KeyRowLayout.room)
    .padding(clear)
    .accessibilityElement(children: .contain)
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .animation(Motion.strong(Motion.crossFade), value: state.note)
    .accessibilityAction(.escape) { send(.main(.toggleFullScreen)) }
    .onChange(of: stays, initial: true) { _, stays in
      send(.fullScreen(.stays(stays)))
    }
    .task(id: Turn(may: rests, uses: touches.uses)) {
      if rests, await wait.lasts() {
        send(.fullScreen(.rested))
      }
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
      .modifier(FullScreenSlide(side: side, isOut: shown.isOut, travel: travel(side)))
    }
  }

  @ViewBuilder private var note: some View {
    if let note = state.note {
      NoteCard(
        note: note.card,
        width: FullScreenLayout.noteWidth,
        act: { answer(note.act) },
        close: { answer(note.close) }
      )
      .padding(.horizontal, rail + RailLayout.gap)
      .transition(.opacity)
    }
  }

  // The first time the sides go slowly, so the way they go is seen.
  private func answer(_ event: MobileEvent) {
    withAnimation(reduceMotion ? Motion.reduced : Motion.sidesTaught) {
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
