import SwiftUI

/// A place in Customize Keys where a dragged key can be let go before iOS 27, whose own reordering (``KeyReorder``)
/// needs none: what it holds, told whether a key it takes is over it, and what the key let go there does. One that does
/// nothing there goes back to its place, as does text dragged from elsewhere, which is no key.
struct KeyDrop<Content: View>: View {
  /// How far past what it holds a key is taken, all round.
  var reach = CGFloat.zero
  /// Whether a key is held. Once none is, none is over it, which iOS doesn't tell where it cancels a drag.
  var isHeld = false
  /// What a key let go here does, by what its drag carries; nil for nothing.
  let drop: (String) -> KeyRowEditorEvent?
  /// Told of a key over it, by what its drag carries, on every frame.
  let hold: (String) -> Void
  let send: (KeyRowEditorEvent) -> Void
  /// What it holds, given whether a dragged key it takes is over it.
  @ViewBuilder let content: (Bool) -> Content
  @State private var isTarget = false

  var body: some View {
    if #available(iOS 27.0, macOS 27.0, *) {
      content(false)
    } else {
      content(isTarget)
        .padding(reach)
        // All of it takes a key: the room round a tile too, and a tile out of sight while it is the one held.
        .contentShape(Rectangle())
        .onDrop(of: [.text], delegate: KeyDropDelegate(isTarget: $isTarget, drop: drop, hold: hold, send: send))
        .onChange(of: isHeld) { isTarget = isTarget && isHeld }
        .padding(-reach)
    }
  }
}

#if DEBUG
  #Preview("A tile that takes a key, light and dark") {
    LightAndDark {
      KeyDrop(drop: { _ in nil }, hold: { _ in }, send: { _ in }) { over in
        KeyTile(cap: PreviewStates.keyRowCap(.command), isTarget: over)
      }
      .padding()
      .background(Colors.listCard)
    }
  }
#endif
