import SwiftUI
import Testing

@testable import EchoUI

struct PadPressTests {
  @Test("a click dips and tints the pad at once, then leaves it exactly at rest, whole and untinted")
  func clickEndsAtRest() {
    let timeline = KeyframeTimeline(initialValue: PadPress()) {
      PadPress.click
    }
    let deepest = timeline.value(time: TouchLayout.padPressIn)
    #expect(deepest.scale == TouchLayout.padPress)
    #expect(deepest.tint == 1)
    let after = timeline.value(time: timeline.duration)
    #expect(after.scale == 1)
    #expect(after.tint == .zero)
  }
}
