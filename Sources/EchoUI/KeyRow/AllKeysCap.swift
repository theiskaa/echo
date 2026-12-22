import SwiftUI

/// A key's face on a cap, as a keyboard's key, in the list of every key: a stronger fill while pressed. It grows with
/// the text as far as the keys row's own keys do, so at the largest sizes the name beside it has the room.
struct AllKeysCap: View {
  let face: KeyRowFace
  let pressed: Bool
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var width = AllKeysLayout.cap.width
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var height = AllKeysLayout.cap.height

  var body: some View {
    KeyRowGlyph(face: face, wordWidth: width - AllKeysLayout.wordInset)
      .frame(width: width, height: height)
      .background(pressed ? Colors.fillPressed : Colors.fill, in: .rect(cornerRadius: AllKeysLayout.capCorner))
  }
}

#if DEBUG
  #Preview("A symbol and a word, at rest and pressed") {
    HStack(spacing: Spacing.m) {
      ForEach([false, true], id: \.self) { pressed in
        AllKeysCap(face: PreviewStates.keyRowCap(.home).face, pressed: pressed)
        AllKeysCap(face: PreviewStates.keyRowCap(.function(5)).face, pressed: pressed)
      }
    }
    .padding()
  }
#endif
