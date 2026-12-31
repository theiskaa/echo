import SwiftUI

/// What the person says in full screen, on one slim card at the glass's foot or its top: the newest words at its start
/// and the talk's keys beside them, so as little of the Mac is covered as can be. A finger drags it to the other end,
/// where it stays from then on, and the small grabber at the edge it leaves by says so. Under both, until the person
/// has sent their words a few times, is how to.
struct FullScreenTalk: View {
  let talk: TalkState
  let card: FullScreenSidesState.Talk
  /// The card is let go of toward the other edge.
  let move: (TalkEdge) -> Void
  let send: (KeyRowEvent) -> Void
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var key = KeyRowLayout.key
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @GestureState(resetTransaction: Transaction(animation: Motion.sideIn)) private var dragged = CGFloat.zero
  // How tall the room is, and the card.
  @State private var room = CGFloat.zero
  @State private var height = CGFloat.zero

  var body: some View {
    slim
      .onGeometryChange(for: CGFloat.self) { proxy in
        proxy.size.height
      } action: { height in
        self.height = height
      }
      .offset(y: FullScreenLayout.talkOffset(dragged: dragged, from: card.edge, way: way))
      .highPriorityGesture(drag)
      .frame(maxWidth: FullScreenLayout.talkWidth)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: edge == .top ? .top : .bottom)
      .onGeometryChange(for: CGFloat.self) { proxy in
        proxy.size.height
      } action: { room in
        self.room = room
      }
      .animation(reduceMotion ? nil : Motion.sideIn, value: card.edge)
      .transition(reduceMotion ? AnyTransition(.opacity) : AnyTransition(comes.combined(with: .opacity)))
  }

  // From the edge it stands at, and back out there.
  private var comes: MoveTransition {
    MoveTransition(edge: edge)
  }

  private var slim: some View {
    VStack(alignment: .leading, spacing: Spacing.xs) {
      HStack(spacing: Spacing.s) {
        TalkPassage(
          talk: talk,
          font: Typography.talkLine(talk.size),
          lines: FullScreenLayout.talkLines,
          fade: FullScreenLayout.talkInset,
          send: send
        )
        .accessibilityHidden(while: talk.hears)
        TalkKeys(talk: talk, axis: .horizontal, key: KeyRowFit.key(key), line: KeyRowFit.key(key), send: send)
          .fixedSize()
      }
      if card.tells {
        hint
      }
    }
    .padding(.vertical, FullScreenLayout.talkInset - KeyRowLayout.padding)
    .padding(.leading, Spacing.l)
    .padding(.trailing, FullScreenLayout.talkInset - KeyRowLayout.padding)
    .background(Colors.page.opacity(TalkLayout.cardGround), in: shape)
    .glassCardApart(radius: TalkLayout.cardCorner)
    .overlay(alignment: edge == .top ? .bottom : .top) { grabber }
    .contentShape(shape)
    // Round the glass too, which grows with the line that comes.
    .animation(Motion.wordIn, value: talk.said)
  }

  // Its room is kept until there are words, so nothing moves as the first comes.
  private var hint: some View {
    Text(talk.hint)
      .font(Typography.small)
      .foregroundStyle(Colors.label)
      .fixedSize(horizontal: false, vertical: true)
      .padding(.bottom, KeyRowLayout.padding)
      .opacity(talk.hasWords ? 1 : 0)
      .accessibilityHidden(while: !talk.hasWords)
  }

  private var grabber: some View {
    Capsule()
      .fill(Colors.tertiaryLabel)
      .frame(width: FullScreenLayout.talkGrabber.width, height: FullScreenLayout.talkGrabber.height)
      .padding(FullScreenLayout.talkGrabberInset)
      .accessibilityElement()
      .accessibilityLabel(card.move)
      .accessibilityAddTraits(.isButton)
      .accessibilityAction { move(card.edge.across) }
  }

  private var drag: some Gesture {
    DragGesture(minimumDistance: FullScreenLayout.handleSlack, coordinateSpace: .global)
      .updating($dragged) { drag, dragged, change in
        dragged = drag.translation.height
        // So the spring takes over at the finger's own speed.
        change.tracksVelocity = true
      }
      .onEnded { drag in
        let thrown = drag.predictedEndTranslation.height
        move(FullScreenLayout.talkLands(thrown: thrown, from: card.edge, way: way))
      }
  }

  // How far apart its two places are.
  private var way: CGFloat {
    max(.zero, room - height)
  }

  private var edge: Edge {
    card.edge == .top ? .top : .bottom
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: TalkLayout.cardCorner)
  }
}

#if DEBUG
  #Preview("Drag it: listening, words and a long text; light and dark") {
    @Previewable @State var edge = TalkEdge.bottom
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.talks, id: \.name) { sample in
          FullScreenTalk(
            talk: sample.state,
            card: FullScreenSidesState.Talk(edge: edge, move: "Move to Top", tells: edge == .bottom),
            move: { edge = $0 },
            send: { _ in }
          )
          .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth / 2)
        }
      }
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
