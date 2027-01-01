import SwiftUI

/// What the person says in full screen, on one slim card over the Mac: the newest words at its start and the talk's
/// keys beside them, or under them on a tall one. A finger drags the card anywhere, and the grip at its corner makes
/// it larger or smaller (``TalkCardLayout``); it stays so from then on.
struct FullScreenTalk: View {
  let talk: TalkState
  let card: FullScreenSidesState.Talk
  /// The person left the card so.
  let leave: (TalkPlace) -> Void
  let send: (KeyRowEvent) -> Void
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var key = KeyRowLayout.key
  @ScaledMetric(relativeTo: .title3) private var line = TalkCardLayout.line
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @GestureState(resetTransaction: Transaction(animation: Motion.sideIn)) private var held: TalkCardLayout.Held?
  // Where a finger just left it, until the state says the same.
  @State private var left: TalkPlace?
  // The corner a resize left the grip at, until the card is moved.
  @State private var pulled: TalkCardLayout.Grip?

  var body: some View {
    GeometryReader { proxy in
      let folds = proxy.reserved(divisionsOnly: true)
      stands(
        TalkCardLayout(
          room: proxy.size,
          key: KeyRowFit.key(key),
          line: line * TalkLayout.share(talk.size),
          folds: folds,
          pulled: pulled
        )
      )
      .animation(reduceMotion ? nil : Motion.slide, value: folds)
      // Another room, as once the device is turned, may leave that corner nowhere to go.
      .onChange(of: proxy.size) { pulled = nil }
    }
    .animation(reduceMotion ? nil : Motion.sideIn, value: card.place)
    .onChange(of: card.place) { left = nil }
    .transition(
      AsymmetricTransition(
        insertion: entrance,
        removal:
          entrance
          .animation(Motion.swapGoing)
      )
    )
  }

  // It goes before what its words may go to comes (``Motion/stripComes(said:)``).
  private var entrance: RowEntrance {
    RowEntrance(travel: reduceMotion ? .zero : TalkCardLayout.comes)
  }

  private var place: TalkPlace {
    left ?? card.place
  }

  private func stands(_ layout: TalkCardLayout) -> some View {
    let frame = layout.frame(place, held: held)
    return words(lines: layout.lines(in: frame.height), stacks: layout.stacks(in: frame.height))
      .frame(width: frame.width, height: frame.height)
      .background(Colors.page.opacity(TalkLayout.cardGround), in: shape)
      .glassCardApart(radius: TalkLayout.cardCorner)
      .overlay(alignment: .top) { grabber }
      .contentShape(shape)
      // Beside the keys' own touch, so the one under a finger shows it; once the card moves none of them is pressed.
      .disabled(held != nil)
      .simultaneousGesture(drag(layout) { .moving($0) })
      // Over the card's drag, so it is none of the grip's, and on the card, so it goes where that goes.
      .overlay { grip(layout, on: frame.size) }
      // So a grip that comes or goes as the card flies on goes with it.
      .geometryGroup()
      .position(x: frame.midX, y: frame.midY)
  }

  private func grip(_ layout: TalkCardLayout, on card: CGSize) -> some View {
    let corner = layout.grip(place)
    return TalkCardGrip(corner: corner, name: self.card.size) { larger in
      settle(layout.stepped(place, larger: larger), pulled: corner)
    }
    .highPriorityGesture(drag(layout) { .sizing($0) })
    .position(layout.grip(corner, on: CGRect(origin: .zero, size: card)))
    // Another at another corner, so it fades there rather than cross the card.
    .id(corner)
    .transition(.opacity)
  }

  private func words(lines: Int, stacks: Bool) -> some View {
    let stand =
      stacks
      ? AnyLayout(VStackLayout(alignment: .trailing, spacing: TalkCardLayout.gap))
      : AnyLayout(HStackLayout(alignment: .bottom, spacing: TalkCardLayout.gap))
    return stand {
      TalkPassage(
        talk: talk,
        font: Typography.talkLine(talk.size),
        lines: lines,
        fade: TalkCardLayout.inset,
        send: send
      )
      .accessibilityHidden(while: talk.hears)
      .frame(maxHeight: .infinity, alignment: stacks ? .topLeading : .leading)
      TalkKeys(talk: talk, axis: .horizontal, key: KeyRowFit.key(key), line: KeyRowFit.key(key), send: send)
        .padding(-KeyRowLayout.padding)
        .fixedSize()
    }
    .padding(.vertical, TalkCardLayout.inset)
    .padding(.leading, Spacing.l)
    .padding(.trailing, TalkCardLayout.inset)
    .animation(Motion.wordIn, value: talk.said)
  }

  private var grabber: some View {
    Capsule()
      .fill(Colors.tertiaryLabel)
      .frame(width: TalkCardLayout.grabber.width, height: TalkCardLayout.grabber.height)
      .padding(TalkCardLayout.grabberInset)
      .accessibilityElement()
      .accessibilityLabel(card.move)
      .accessibilityAddTraits(.isButton)
      .accessibilityAction { settle(place.across) }
  }

  private func drag(
    _ layout: TalkCardLayout,
    as held: @escaping (CGSize) -> TalkCardLayout.Held
  ) -> some Gesture {
    DragGesture(minimumDistance: TalkCardLayout.slack, coordinateSpace: .global)
      .updating($held) { drag, now, change in
        let held = held(drag.translation)
        now = held
        // So the spring takes over at the finger's own speed, but not for a size, which would swing past it.
        change.tracksVelocity = !held.sizes
      }
      .onEnded { drag in
        let held = TalkCardLayout.letGo(held, gone: drag.translation, thrown: drag.predictedEndTranslation)
        settle(layout.place(place, letGo: held), pulled: held.sizes ? layout.grip(place) : nil)
      }
  }

  // The card stays at `place`, its grip where a resize had it.
  private func settle(_ place: TalkPlace, pulled: TalkCardLayout.Grip? = nil) {
    withAnimation(reduceMotion ? nil : Motion.sideIn) {
      left = place
      self.pulled = pulled
    }
    leave(place)
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: TalkLayout.cardCorner)
  }
}

#if DEBUG
  #Preview("Drag it, and pull its corner: listening, words and a long text; light and dark") {
    @Previewable @State var place = TalkPlace()
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.talks, id: \.name) { sample in
          FullScreenTalk(
            talk: sample.state,
            card: FullScreenSidesState.Talk(place: place, move: "Move to Top", size: "Card Size"),
            leave: { place = $0 },
            send: { _ in }
          )
          .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth / 2)
        }
      }
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
