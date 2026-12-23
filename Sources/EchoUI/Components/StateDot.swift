import SwiftUI

/// A small coloured dot before a state: green sharing or watching, blue controlling, orange waiting. A live Mac's in
/// the sidebar is one the splash's disc may land on.
struct StateDot: View {
  let color: Color
  var side = ControlLayout.dot
  @Environment(\.splashLandsOnDot) private var splashLands
  @Environment(\.splashLandings) private var landings

  var body: some View {
    SplashOffer(kind: splashLands ? .live : nil, landings: landings) { showsDisc in
      Circle()
        .fill(color)
        .opacity(showsDisc ? 1 : 0)
        .frame(width: side, height: side)
    }
    .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("Each colour") {
    HStack {
      StateDot(color: Colors.live)
      StateDot(color: Colors.acting)
      StateDot(color: Colors.waiting)
      StateDot(color: Colors.resting)
    }
    .padding()
  }
#endif
