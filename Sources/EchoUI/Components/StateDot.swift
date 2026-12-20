import SwiftUI

/// A small coloured dot before a state: green sharing or watching, blue controlling, orange waiting.
struct StateDot: View {
  let color: Color
  var side = ControlLayout.dot

  var body: some View {
    Circle()
      .fill(color)
      .frame(width: side, height: side)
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
