import SwiftUI

/// What a card of the keys row holds while the person talks to type (``TalkCard``): the ✕ that throws the words away on
/// the left one, how loud they are on the keys', with their words where the row has the width, and on
/// the tools' the two keys that type the words (``TalkKeys``).
struct TalkPiece: View {
  let card: KeyRowGlassID
  let talk: TalkState
  /// Whether the words stand beside the meter (``TalkStand/holdsWords``).
  var holdsWords = false
  /// A key's height, as scaled.
  let key: CGFloat
  let send: (KeyRowEvent) -> Void

  var body: some View {
    switch card {
    case .left: keys([.discard])
    case .middle where holdsWords: TalkLine(talk: talk, send: send)
    case .middle: TalkMeter(axis: .horizontal)
    case .right: keys([.typeAndReturn, .type])
    }
  }

  private func keys(_ ends: [TalkEnd]) -> some View {
    TalkKeys(talk: talk, ends: ends, axis: .horizontal, key: key, line: key, send: send)
  }
}

#if DEBUG
  #Preview("Each card's, light and dark") {
    LightAndDark {
      HStack(spacing: KeyRowLayout.cardGap) {
        ForEach([KeyRowGlassID.left, .middle, .right], id: \.self) { card in
          TalkPiece(card: card, talk: PreviewStates.talkWords, key: KeyRowLayout.key) { _ in }
            .frame(height: KeyRowFit.height(key: KeyRowLayout.key))
            .glassCard(radius: KeyRowFit.height(key: KeyRowLayout.key) / 2)
        }
      }
      .frame(width: PreviewStates.phoneWidth)
      .environment(PreviewStates.talkBeat)
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
