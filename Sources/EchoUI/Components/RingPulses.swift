import SwiftUI

/// Three rings that leave the middle of the square they are given in turn, each widening as it fades, for as long as
/// they show; none with Reduce Motion on.
struct RingPulses: View {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var start = Date.now

  var body: some View {
    if !reduceMotion {
      TimelineView(.animation) { context in
        ZStack {
          ForEach(0..<MainLayout.ringCount, id: \.self) { ring in
            pulse(RingPulse.at(context.date.timeIntervalSince(start), ring: ring))
          }
        }
      }
    }
  }

  private func pulse(_ ring: RingPulse) -> some View {
    Circle()
      .stroke(Color.accentColor, lineWidth: MainLayout.ringWidth)
      .scaleEffect(ring.scale)
      .opacity(ring.opacity)
  }
}

#if DEBUG
  #Preview("Pulsing, light and dark") {
    LightAndDark {
      RingPulses()
        .frame(width: MainLayout.rings, height: MainLayout.rings)
        .padding(Spacing.xxxl)
        .background(Colors.card)
    }
  }
#endif
