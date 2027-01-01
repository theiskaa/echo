import SwiftUI

/// The shade at an edge of a card of keys that more wait past, as if they went under it there: between the last key's
/// sign and the edge, so it lies over none.
struct KeysWaiting: View {
  /// Whether keys wait past the edge.
  let shows: Bool
  /// The edge.
  let edge: Edge

  var body: some View {
    let across = edge == .leading || edge == .trailing
    EllipticalGradient(colors: [Colors.keysWaiting, .clear], center: edge.point)
      .frame(width: across ? KeyRowLayout.waitingShade : nil, height: across ? nil : KeyRowLayout.waitingShade)
      .opacity(shows ? 1 : 0)
      .allowsHitTesting(false)
  }
}

#if DEBUG
  #Preview("At the end of a card and at its foot, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.xl) {
        ForEach([Edge.trailing, .bottom], id: \.self) { edge in
          Color.clear
            .frame(width: KeyRowLayout.key, height: KeyRowLayout.key)
            .overlay(alignment: edge == .trailing ? .trailing : .bottom) { KeysWaiting(shows: true, edge: edge) }
        }
      }
      .padding()
    }
  }
#endif
