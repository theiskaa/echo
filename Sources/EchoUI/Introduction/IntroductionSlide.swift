import SwiftUI

/// The move from one introduction page to the next, for one of a page's parts: the old page's go to one side as they
/// fade and the new one's come from the other, the title first and the rest a moment later; going back, the other way
/// round. With Reduce Motion they only fade, together.
struct IntroductionSlide: Transition {
  /// How long after the title this part moves, in seconds.
  var delay: Double = 0

  func body(content: Content, phase: TransitionPhase) -> some View {
    content.modifier(Move(phase: phase, delay: delay))
  }

  private struct Move: ViewModifier {
    let phase: TransitionPhase
    let delay: Double
    @Environment(\.introductionForward) private var forward
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
      content
        .opacity(phase.isIdentity ? 1 : 0)
        .animation(reduceMotion ? Motion.reduced : Motion.introductionFade.delay(delay), value: phase)
        .offset(x: reduceMotion ? 0 : offset)
        .animation(reduceMotion ? Motion.reduced : Motion.introductionMove.delay(delay), value: phase)
    }

    private var offset: CGFloat {
      switch phase {
      case .willAppear: forward ? Motion.introductionSlide : -Motion.introductionSlide
      case .identity: 0
      case .didDisappear: forward ? -Motion.introductionSlide : Motion.introductionSlide
      }
    }
  }
}

#if DEBUG
  #Preview("Click to go on and back") {
    @Previewable @State var way = IntroductionWay(at: PreviewStates.introductionStops[0])
    @Previewable @State var stop = PreviewStates.introductionStops[0]
    VStack {
      Text(stop.step.rawValue)
        .font(Typography.introductionTitle)
        .id(stop)
        .transition(IntroductionSlide())
      Text(PreviewStates.introductionWelcome.line)
        .id(stop)
        .transition(IntroductionSlide(delay: Motion.introductionLine))
    }
    .animation(Motion.introductionMove, value: stop)
    .environment(\.introductionForward, way.isForward(to: stop, in: PreviewStates.introductionSteps))
    .onChange(of: stop) { way.go(to: stop) }
    .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth)
    .background(Colors.page)
    .onTapGesture {
      let stops = PreviewStates.introductionStops
      stop = stop == stops[0] ? stops[1] : stops[0]
    }
  }
#endif
