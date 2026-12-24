import SwiftUI
import Testing

@testable import EchoUI

struct IntroductionStepMarksTests {
  @Test("the row of step marks is as wide at every step, and no two of its marks touch")
  func evenlyApart() {
    let count = 4
    for present in 0..<count {
      let marks: [ClosedRange<CGFloat>] = (0..<count)
        .map { place in
          let start = IntroductionLayout.stepStart(place, present: present)
          return start...(start + (place == present ? IntroductionLayout.stepWide : IntroductionLayout.step))
        }
      #expect(marks[0].lowerBound == 0)
      #expect(marks[count - 1].upperBound == IntroductionLayout.stepsWidth(count))
      for (mark, next) in zip(marks, marks.dropFirst()) {
        #expect(next.lowerBound - mark.upperBound == IntroductionLayout.stepGap)
      }
    }
  }
}
