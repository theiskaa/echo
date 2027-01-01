import SwiftUI

/// The keys row's place at the foot of the picture's room, as one container of glass: while the person watches a Mac
/// they may control, the watching bar (``WatchingBar``), which stands where the row's cards will; while they control
/// it, the row. Taking control turns the bar's glass into the row's cards in place, on one spring of the switch's time
/// with no give (``Motion/rowMorph``), so the glass never swings past the edges the two share, as its words fade into
/// the keys; giving control back turns the cards into the bar again. A spring takes over from wherever the last switch
/// stood, so a switch back halfway turns round without a jump. Both are the row's height, so the picture's room above
/// them never changes with the switch. With Reduce Motion the two only fade. Actions on the bar opens the command
/// palette as Actions on the row does. The keys take no touch for a moment as they come (``KeysSettle``).
struct KeyRowSlot<Strip: View>: View {
  /// The keys row, while it shows.
  let keys: KeyRowState?
  /// The watching bar, while the person watches a Mac they may control.
  let watching: WatchingBarState?
  /// The strip of typed text over the row, while there is one.
  let strip: Strip?
  /// Whether that text was said (``KeyRow/stripWasSaid``).
  var stripWasSaid = false
  /// Whether the row may take two lines, which the bar then stands across the first of.
  var stacks = false
  /// How far over the row a fold it stands right under reaches (``PictureRoom/crease``).
  var crease: CGFloat = 0
  /// The tallest the row's keys stand (``VisitLayout/mostKey``).
  var mostKey: CGFloat = .infinity
  /// Whether the pad holds what the person says while they talk to type (``PadCards/talk``).
  var padTalks = false
  /// Whether the open ground over the row does, on a card (``VisitLayout/groundTalks``).
  var groundTalks = false
  /// Where the trackpad stands, or would, in the row's own space (``VisitLayout/cardsPlace``); nil for none.
  var pad: CGRect?
  let send: (KeyRowEvent) -> Void
  /// Starts controlling the Mac, as Take Control on the bar asks.
  let take: () -> Void
  @Namespace private var glass
  @Environment(WindowPictures.self) private var pictures: WindowPictures?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    GlassEffectContainer(spacing: KeyRowLayout.glassReach) {
      if let watching {
        WatchingBar(bar: watching, stacks: stacks, mostKey: mostKey, take: take) { send(.activate(.palette)) }
          .transition(swap)
      } else if let keys {
        KeyRow(
          state: keys,
          send: send,
          strip: strip,
          stripWasSaid: stripWasSaid,
          stacks: stacks,
          crease: crease,
          mostKey: mostKey,
          padTalks: padTalks,
          groundTalks: groundTalks,
          pad: pad
        )
        .transition(swap)
      }
    }
    .environment(\.keyRowGlass, reduceMotion ? nil : glass)
    // Outside the container, which draws its glass over everything in it that has none.
    .modifier(KeyRowPopupLayer(crease: crease))
    // Outside the layer over it, so nothing drawn unseen opens there.
    .modifier(
      Rehearsal(wait: .rehearsal()) {
        // Once a visit: the row goes while the palette shows, and comes back as it closes.
        if let cards = watching?.cards ?? keys?.cards, pictures?.areRehearsed != true {
          KeyRowRehearsal<Strip>(cards: cards, stacks: stacks)
            .onDisappear { pictures?.areRehearsed = true }
        }
      }
    )
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .modifier(KeysSettle(watching: watching != nil, talks: keys?.talk != nil))
    .transaction(value: watching == nil) { change in
      change.animation = reduceMotion ? Motion.reduced : Motion.rowMorph
    }
    // Into an empty place and out of it, on the change's own curve where it comes with one, as the command palette's.
    .transaction(value: watching == nil && keys == nil) { change in
      change.animation = change.animation ?? (reduceMotion ? Motion.reduced : Motion.rowMorph)
    }
  }

  // What goes fades at once, so nothing of it shows past the glass as the glass parts or joins under it; what comes
  // fades in with the glass.
  private var swap: AnyTransition {
    .asymmetric(
      insertion: AnyTransition(.opacity),
      removal: AnyTransition(.opacity)
        .animation(Motion.strong(Motion.crossFade))
    )
  }
}

#if DEBUG
  #Preview("Watching, and controlling, at a phone's width") {
    VStack(spacing: Spacing.l) {
      KeyRowSlot<EmptyView>(keys: nil, watching: PreviewStates.watchingBar, strip: nil, send: { _ in }) {}
      KeyRowSlot<EmptyView>(keys: PreviewStates.keyRow, watching: nil, strip: nil, send: { _ in }) {}
    }
    .frame(width: 377)
    .sampleOver(PreviewStates.wallpaper)
  }
#endif
