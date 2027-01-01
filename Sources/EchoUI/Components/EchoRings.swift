import SwiftUI

/// Echo's mark while connecting, with three rings leaving it in turn, each widening as it fades, for as long as it
/// shows. With Reduce Motion on there are no rings and the mark holds still, dimmed.
struct EchoRings: View {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ZStack {
      RingPulses()
      EchoMark(active: false)
        .foregroundStyle(Color.accentColor)
        .opacity(reduceMotion ? Motion.breatheStill : 1)
        .frame(width: MainLayout.ringMark, height: MainLayout.ringMark)
    }
    .frame(width: MainLayout.rings, height: MainLayout.rings)
    .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("Pulsing") {
    EchoRings()
      .padding(Spacing.xxxl)
      .background(Colors.card)
  }

  #Preview("Pulsing, dark") {
    EchoRings()
      .padding(Spacing.xxxl)
      .background(Colors.card)
      .preferredColorScheme(.dark)
  }
#endif
