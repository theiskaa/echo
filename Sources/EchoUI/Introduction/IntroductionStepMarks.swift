import SwiftUI

/// Which step of the introduction a page is, at the foot of the Mac's window: a small mark a step and a wide one over
/// the present one's, which goes to its next place as the ones it passes make room. With Reduce Motion one row of them
/// fades to the next.
struct IntroductionStepMarks: View {
  let steps: IntroductionSteps
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ZStack(alignment: .leading) {
      ForEach(0..<steps.count, id: \.self) { place in
        Capsule()
          .fill(Colors.introductionStep)
          .frame(width: IntroductionLayout.step)
          .offset(x: IntroductionLayout.stepStart(place, present: present))
      }
      Capsule()
        .fill(Colors.label)
        // The label's colour lets a little through, and a small mark goes under it.
        .background(Colors.page, in: .capsule)
        .frame(width: IntroductionLayout.stepWide)
        .offset(x: IntroductionLayout.stepStart(present, present: present))
    }
    .frame(
      width: IntroductionLayout.stepsWidth(steps.count),
      height: IntroductionLayout.step,
      alignment: .leading
    )
    .flipsForRightToLeftLayoutDirection(true)
    .id(reduceMotion ? present : nil)
    .transition(Motion.introductionSwap)
    .animation(Motion.introductionMove(still: reduceMotion), value: present)
    .accessibilityElement()
    .accessibilityLabel(steps.spoken)
  }

  private var present: Int {
    steps.present - 1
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
