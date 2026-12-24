import SwiftUI

/// Which step of the introduction a page is, at the foot of the Mac's window: a small mark a step and a wide one over
/// the present one's, which goes to its next place as the ones it passes make room. With Reduce Motion each that would
/// move fades out where it was and in where it goes, and the others stay as they are.
struct IntroductionStepMarks: View {
  let steps: IntroductionSteps
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ZStack(alignment: .leading) {
      ForEach(0..<steps.count, id: \.self) { place in
        Capsule()
          .fill(Colors.introductionStep)
          .frame(width: IntroductionLayout.step)
          .modifier(Start(start: IntroductionLayout.stepStart(place, present: present)))
      }
      Capsule()
        .fill(Colors.label)
        // The label's colour lets a little through, and a small mark goes under it.
        .background(Colors.page, in: .capsule)
        .frame(width: IntroductionLayout.stepWide)
        .modifier(Start(start: IntroductionLayout.stepStart(present, present: present)))
    }
    .frame(
      width: IntroductionLayout.stepsWidth(steps.count),
      height: IntroductionLayout.step,
      alignment: .leading
    )
    .flipsForRightToLeftLayoutDirection(true)
    .animation(Motion.introductionMove(still: reduceMotion), value: present)
    .accessibilityElement()
    .accessibilityLabel(steps.spoken)
    .accessibilityAddTraits(.isStaticText)
  }

  private var present: Int {
    steps.present - 1
  }

  // Where a mark starts across the row.
  private struct Start: ViewModifier {
    let start: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
      content
        .offset(x: start)
        .id(reduceMotion ? start : nil)
        .transition(Motion.introductionSwap)
    }
  }
}

#if DEBUG
  #Preview("Click to go on, light and dark") {
    @Previewable @State var present = 1
    LightAndDark {
      IntroductionStepMarks(steps: PreviewStates.introductionSteps(at: present))
        .padding()
        .background(Colors.page)
    }
    .onTapGesture { present = present % 3 + 1 }
  }
#endif
