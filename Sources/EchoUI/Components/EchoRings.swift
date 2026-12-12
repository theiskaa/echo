import SwiftUI

/// Echo's mark while connecting, with three rings leaving it in turn, each widening as it fades, for as long as it
/// shows. With Reduce Motion on there are no rings and the mark holds still, dimmed.
struct EchoRings: View {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var start = Date.now

  var body: some View {
    ZStack {
      if !reduceMotion {
        TimelineView(.animation) { context in
          ZStack {
            ForEach(0..<MainLayout.ringCount, id: \.self) { ring in
              pulse(RingPulse.at(context.date.timeIntervalSince(start), ring: ring))
            }
          }
        }
      }
      EchoMark(active: false)
        .foregroundStyle(Color.accentColor)
        .opacity(reduceMotion ? Motion.breatheStill : 1)
        .frame(width: MainLayout.ringMark, height: MainLayout.ringMark)
    }
    .frame(width: MainLayout.rings, height: MainLayout.rings)
    .accessibilityHidden(true)
  }

  private func pulse(_ ring: RingPulse) -> some View {
    Circle()
      .stroke(Color.accentColor, lineWidth: MainLayout.ringWidth)
      .scaleEffect(ring.scale)
      .opacity(ring.opacity)
  }
}

#if DEBUG
  #Preview("Pulsing") {
    EchoRings()
      .padding(Spacing.xxxl)
      .background(Palette.card)
  }

  #Preview("Pulsing, dark") {
    EchoRings()
      .padding(Spacing.xxxl)
      .background(Palette.card)
      .preferredColorScheme(.dark)
  }
#endif
