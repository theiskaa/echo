import SwiftUI

/// A place in Customize Keys where a dragged key can be let go before iOS 27, whose own reordering (``KeyReorder``)
/// needs none: what it holds, told whether a key is over it, and what the key let go there does. Text dragged from
/// elsewhere is no key, and is turned away by what the drop answers.
struct KeyDrop<Content: View>: View {
  /// How far past what it holds a key is taken, all round.
  var reach = CGFloat.zero
  /// A key let go here, by what its drag carried; answers whether it was taken.
  let drop: (String) -> Bool
  /// What it holds, given whether a dragged key is over it.
  @ViewBuilder let content: (Bool) -> Content
  @State private var isTarget = false

  var body: some View {
    if #available(iOS 27.0, macOS 27.0, *) {
      content(false)
    } else {
      content(isTarget)
        .padding(reach)
        .dropDestination(for: String.self) { dragged, _ in
          dragged.first
            .map(drop) ?? false
        } isTargeted: { over in
          isTarget = over
        }
        .padding(-reach)
    }
  }
}

#if DEBUG
  #Preview("A tile that takes a key, light and dark") {
    LightAndDark {
      KeyDrop(drop: { _ in true }) { over in
        KeyTile(cap: PreviewStates.keyRowCap(.command), isTarget: over)
      }
      .padding()
      .background(Colors.listCard)
    }
  }
#endif
