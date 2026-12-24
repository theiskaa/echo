import SwiftUI

/// The cards on the page's ground round a picture under the bar (``GroundCardPlace``): the tip about the keys, right
/// under the keys row and as wide where the ground has the room, and the files card right under it, which stays where
/// the tip left it once the person puts that away (``KeptRoom``).
struct GroundCards: View {
  let place: GroundCardPlace
  /// The tip while the ground holds it; nil while there is none, or another place does.
  let tip: KeyRowTip?
  /// Whether the tip's button can do what it says.
  let tipActs: Bool
  /// The files card; nil while no file goes or comes.
  let files: CornerCardState?
  /// Does what the tip's button or its ✕ asks.
  let answerTip: (KeyRowEvent) -> Void
  /// Does what the files card's action names.
  let act: () -> Void
  /// Cancels the files, or puts away what the card says of them.
  let cancel: () -> Void
  // The tip's height as it last showed.
  @State private var tipHeight: CGFloat = .zero
  // The room the files card keeps of a tip the person put away from over it.
  @State private var kept = KeptRoom()
  @Environment(\.dynamicTypeSize) private var typeSize

  var body: some View {
    GroundCardLayout(place: place) {
      VStack(alignment: .trailing, spacing: CornerCardLayout.noteGap) {
        if let note = tip?.note {
          card(note)
            .id(note)
            .transition(.opacity)
        } else if let over {
          Color.clear
            .frame(height: over)
        }
        CornerCardCorner(
          state: files,
          atTop: !place.inLine,
          fit: place.inLine ? nil : CornerCardLayout.fit(width: place.frame.width, at: typeSize),
          face: place.inLine ? .line(height: place.frame.height) : .solid,
          primary: act,
          cancel: cancel
        )
      }
      .animation(Motion.strong(Motion.crossFade), value: tip)
      .animation(Motion.strong(Motion.crossFade), value: over)
    }
    .onChange(of: tip) { _, tip in
      kept.follow(note: tip?.note, files: keeps)
    }
    .onChange(of: keeps) { _, keeps in
      kept.follow(note: tip?.note, files: keeps)
    }
  }

  private func card(_ note: NoteCardState) -> some View {
    NoteCard(
      note: note,
      width: place.frame.width,
      canAct: tipActs,
      act: {
        kept.putAway(tipHeight)
        tip.map { answerTip($0.action) }
      },
      close: {
        kept.putAway(tipHeight)
        answerTip(.closeTip)
      }
    )
    .onGeometryChange(for: CGFloat.self) { proxy in
      proxy.size.height
    } action: { height in
      tipHeight = height
    }
  }

  // Whether a files card shows where a tip would stand over it.
  private var keeps: Bool {
    files != nil && place.holdsTip(at: typeSize)
  }

  // The room a tip put away leaves the files card.
  private var over: CGFloat? {
    kept.over(note: tip?.note, files: keeps)
  }
}

#if DEBUG
  #Preview("The tip over the files card under a phone's keys, then the files card alone; light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        cards(tip: PreviewStates.pasteTip)
        cards(tip: nil)
      }
      .padding()
      .background(Colors.page)
    }
  }

  @MainActor private func cards(tip: KeyRowTip?) -> some View {
    let ground = CGRect(x: 0, y: 0, width: PreviewStates.phoneWidth, height: 220)
    return GroundCards(
      place: GroundCardPlace(inLine: false, frame: ground),
      tip: tip,
      tipActs: true,
      files: PreviewStates.sendingOne,
      answerTip: { _ in },
      act: {},
      cancel: {}
    )
    .frame(width: ground.width, height: ground.height)
  }
#endif
