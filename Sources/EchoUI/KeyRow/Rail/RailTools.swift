import SwiftUI

/// The keys' tools standing at the foot of the tools' rail beside a sideways picture, under the thumb the keys' rail
/// leaves free (``RailKeys``), its lines level with the keys' across the picture
/// (``KeyRowFit/toolsRise(height:key:lines:spare:)``): one card, a key to a line, top to bottom Actions where the row
/// holds it, the microphone, the person's own keys there in full screen, More, the arrows and the on-screen keyboard's
/// key, a circle where one stands alone. More swaps the keys on the keys' rail (``KeyRail``) for the shortcut keys, and
/// All Keys takes Actions' place while they show, which opens the list of every key from itself (``AllKeysPlace``).
/// While the person talks to type the card closes to its foot or opens from it to hold a talk's three keys
/// (``TalkCard``, ``TalkKeys``). While the person watches a Mac they may control the card closes to a circle round
/// Actions, which stays where it is as the others fade and the card opens again (``WatchingActions``). None of them
/// scrolls: where the rail's room is less than a key's height each, they share it
/// (``KeyRowFit/tools(height:key:lines:)``). While input doesn't go to the Mac they are dimmed and take no touch, a
/// finger on the card only told (``KeyRowDimmedTouch``).
struct RailTools: View {
  /// The keys' cards, which taking control brings while the person watches.
  let cards: KeyRowCards
  /// The keys; nil while the person watches.
  let state: KeyRowState?
  /// What the person who watches has; nil while they control the Mac.
  var watching: WatchingBarState?
  /// How tall a room the keys' rail across the picture has for its card, which this one ends with; none, and it ends at
  /// its rail's foot.
  var keysRoom = CGFloat.zero
  /// Opens the command palette while the person watches, as Actions does among the keys.
  var actions: () -> Void = {}
  let send: (KeyRowEvent) -> Void
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var scaled = KeyRowLayout.key
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    // The room the rail leaves its tools, which their lines share.
    GeometryReader { room in
      let line = KeyRowFit.tools(height: room.size.height, key: scaled, lines: cells.tools.count)
      let rise = rise(line: line, height: room.size.height)
      card(
        line: line,
        talkLine: KeyRowFit.tools(height: room.size.height - rise, key: scaled, lines: TalkEnd.allCases.count)
      )
      .padding(.bottom, rise)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }
    .disabled(state?.isEnabled == false)
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .animation(Motion.keysSwap, value: state?.swapped)
    .animation(Motion.strong(Motion.crossFade), value: state?.talk == nil)
    .animation(Motion.strong(Motion.crossFade), value: state?.isEnabled)
  }

  // The card, its keys' lines `line` tall, and a talk's keys' `talkLine`.
  private func card(line: CGFloat, talkLine: CGFloat) -> some View {
    let padding = KeyRowLayout.padding * 2
    let height = line * CGFloat(cells.tools.count) + padding
    let talkHeight = talkLine * CGFloat(TalkEnd.allCases.count) + padding
    let width = KeyRowFit.height(key: scaled)
    // Closer together in a card closed for a talk, so as it opens they spread with it and its edge cuts none.
    let stand = (state?.talk == nil ? height : talkHeight) - padding
    let pitch = stand / CGFloat(max(cells.tools.count, 1))
    // How far the circle round Actions reaches over its line, where the lines are lower than a key.
    let over = watching == nil ? .zero : (KeyRowFit.key(scaled) - line) / 2
    return VStack(spacing: .zero) {
      ForEach(cells.tools.indices, id: \.self) { index in
        ZStack {
          if let state {
            RailKey(cell: cells.tools[index], state: state, width: KeyRowFit.key(scaled), height: line, send: send)
              // As one: a symbol on glass keeps its whole ink as it fades.
              .compositingGroup()
              .transition(index == .zero ? actionsSwap : keysSwap)
          }
        }
        .frame(height: pitch)
      }
    }
    .frame(width: KeyRowFit.key(scaled), height: height - padding, alignment: .bottom)
    .overlay(alignment: .top) {
      if let watching {
        WatchingActions(
          name: watching.actions,
          side: width,
          scale: KeyRowFit.marks(key: KeyRowFit.key(scaled), line: line),
          open: actions
        )
        .frame(height: line)
        .transition(actionsSwap)
      }
    }
    .animation(Motion.swapGoing, value: watching == nil)
    .padding(.top, over)
    .frame(height: watching == nil ? height - padding : KeyRowFit.key(scaled), alignment: .top)
    .padding(KeyRowLayout.padding)
    .modifier(
      TalkCard(
        talk: state?.talk,
        place: CGRect(x: .zero, y: height - talkHeight, width: width, height: talkHeight),
        radius: width / 2
      ) { talk in
        TalkKeys(talk: talk, axis: .vertical, key: KeyRowFit.key(scaled), line: talkLine, send: send)
      }
    )
    .offset(y: -over)
    .frame(height: height, alignment: .top)
    .animation(reduceMotion ? nil : Motion.rowMorph, value: watching == nil)
    .modifier(KeyRowDimmedTouch(send: send))
  }

  // Actions as the person takes control and gives it back: the same symbol in one place, so the one goes as the other
  // comes and nothing of it moves, but where it isn't first among the tools.
  private var actionsSwap: AnyTransition {
    cells.tools.first?.mine == .palette ? .identity : keysSwap
  }

  // The keys that come and go under it, rising a little as the keys across the picture do.
  private var keysSwap: AnyTransition {
    AnyTransition(PlaceSwap(rise: reduceMotion ? .zero : Motion.keysSwapRise))
  }

  // How far over the rails' foot the card stands, its lines so tall in a room of its own `height` tall.
  private func rise(line: CGFloat, height: CGFloat) -> CGFloat {
    KeyRowFit.toolsRise(
      height: keysRoom,
      key: scaled,
      lines: cells.keys.count,
      spare: height - KeyRowLayout.padding * 2 - line * CGFloat(cells.tools.count)
    )
  }

  private var cells: RailKeys.Cards {
    RailKeys.cards(cards)
  }
}

#if DEBUG
  #Preview("While the person talks to type, light and dark") {
    LightAndDark {
      HStack(alignment: .bottom, spacing: Spacing.l) {
        RailTools(
          cards: PreviewStates.keyRow.cards,
          state: PreviewStates.keyRow(talking: PreviewStates.talkListening)
        ) { _ in }
        .frame(width: RailLayout.width(key: KeyRowLayout.key), height: 240)
      }
      .sampleOver(PreviewStates.wallpaper)
    }
  }

  #Preview("The person's keys, the shortcut keys and a hardware keyboard, light and dark") {
    LightAndDark {
      HStack(alignment: .bottom, spacing: Spacing.l) {
        ForEach(PreviewStates.railRows.indices, id: \.self) { index in
          RailTools(cards: PreviewStates.railRows[index].cards, state: PreviewStates.railRows[index]) { _ in }
            .frame(width: RailLayout.width(key: KeyRowLayout.key), height: 240)
        }
      }
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
