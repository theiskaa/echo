import SwiftUI

/// The cards on the page's ground round a picture under the bar (``GroundCardPlace``): the tip about the keys, right
/// under the keys row and as wide where the ground has the room, and the files card under it. The files card keeps the
/// place it came at until it goes, so as the tip above it is put away nothing comes under the finger that did it.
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
  // The tip the files card came under, or that came over it, whose room it keeps.
  @State private var stood: KeyRowTip?
  @Environment(\.dynamicTypeSize) private var typeSize

  var body: some View {
    GroundCardLayout(place: place) {
      VStack(alignment: .trailing, spacing: CornerCardLayout.noteGap) {
        if place.holdsTip(files: files != nil, at: typeSize), let card = tip ?? (files == nil ? nil : stood) {
          NoteCard(
            note: card.note,
            width: place.frame.width,
            canAct: tipActs,
            act: { answerTip(card.action) },
            close: { answerTip(.closeTip) }
          )
          .id(card.note)
          .opacity(tip == nil ? 0 : 1)
          .allowsHitTesting(tip != nil)
          .accessibilityHidden(tip == nil)
          .transition(.opacity)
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
    }
    .onChange(of: tip, initial: true) { _, now in
      stood = now ?? (files == nil ? nil : stood)
    }
    .onChange(of: files == nil) { _, gone in
      if gone {
        stood = tip
      }
    }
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
