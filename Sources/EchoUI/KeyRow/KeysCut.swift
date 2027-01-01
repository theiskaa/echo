import SwiftUI

/// The keys of a card that scrolls at one of its edges, as a mask over them: a key cut there fades into the edge, or
/// under Increase Contrast is left out, and none at rest is touched, as a key that looked faint would look off.
struct KeysCut: View {
  /// How much of the key cut at the edge shows; none where none is cut.
  let cut: CGFloat
  /// The edge it is cut at.
  let edge: Edge
  @Environment(\.colorSchemeContrast) private var contrast

  var body: some View {
    let across = edge == .leading || edge == .trailing
    let fades = contrast != .increased
    let size = fades ? min(cut, KeyRowLayout.fade) : cut
    LinearGradient(colors: [.clear, fades ? .black : .clear], startPoint: edge.point, endPoint: edge.farPoint)
      .frame(width: across ? size : nil, height: across ? nil : size)
  }
}

#if DEBUG
  #Preview("A key cut at the end of a card") {
    HStack(spacing: .zero) {
      Color.black
      KeysCut(cut: KeyRowLayout.cell, edge: .trailing)
    }
    .frame(width: KeyRowLayout.cell * 2, height: KeyRowLayout.key)
    .padding()
  }
#endif
