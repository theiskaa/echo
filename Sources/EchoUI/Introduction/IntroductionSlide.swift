import SwiftUI

/// The move from one introduction page to the next, for one of a page's parts: the old page's go at once toward where
/// the person came from as they fade, and once they are faint the new one's come from the other side, the title first
/// and the rest a moment later; going back, the other way round. To and from the welcome the new ones wait until the
/// mark is clear of where they stand. A page the person comes back to as it leaves turns round from where it is. With
/// Reduce Motion they only fade, together.
struct IntroductionSlide: Transition {
  /// The stop the part is a page of.
  let stop: IntroductionWay.Stop
  /// How long after the title this part comes, in seconds.
  var delay: Double = 0

  func body(content: Content, phase: TransitionPhase) -> some View {
    content.modifier(Move(comes: phase.isIdentity, stop: stop, delay: delay))
  }

  private struct Move: ViewModifier {
    let comes: Bool
    let stop: IntroductionWay.Stop
    let delay: Double
    @Environment(\.introductionWay) private var way
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
      content
        .opacity(comes ? 1 : 0)
        .animation(Motion.introductionPart(comes: comes, after: wait), value: comes)
        .offset(x: comes || reduceMotion ? 0 : side)
        .animation(Motion.introductionMove(still: reduceMotion, after: comes ? wait : 0), value: comes)
    }

    private var wait: Double {
      guard !reduceMotion else {
        return Motion.introductionTurn
      }
      return (way?.movesMark == true ? Motion.introductionPass : Motion.introductionTurn) + delay
    }

    private var side: CGFloat {
      way?.isAhead(stop) == false ? -Motion.introductionSlide : Motion.introductionSlide
    }
  }
}

#if DEBUG
  #Preview("Click to go on and back") {
    @Previewable @State var way = IntroductionWay(at: PreviewStates.introductionStops[0])
    @Previewable @State var stop = PreviewStates.introductionStops[0]
    VStack {
      Text(stop.place, format: .number)
        .font(Typography.introductionTitle)
        .id(stop)
        .transition(IntroductionSlide(stop: stop))
      Text(PreviewStates.introductionWelcome.line)
        .id(stop)
        .transition(IntroductionSlide(stop: stop, delay: Motion.introductionLine))
    }
    .animation(Motion.introductionMove(still: false), value: stop)
    .environment(\.introductionWay, way.gone(to: stop))
    .onChange(of: stop) { way = way.gone(to: stop) }
    .frame(width: PreviewStates.phoneWidth, height: PreviewStates.phoneWidth)
    .background(Colors.page)
    .onTapGesture {
      let stops = PreviewStates.introductionStops
      stop = stop == stops[0] ? stops[1] : stops[0]
    }
  }
#endif
