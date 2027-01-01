import CoreGraphics
import Testing

@testable import EchoUI

@MainActor
struct FormTitleLineTests {
  @Test("the touch of the words at a title's end stops where the group under the title begins, also at small text")
  func touchStopsAtTheGroup() {
    // A footnote's line at iOS's smallest text size, the shortest the title's line is there.
    let shortestLine: CGFloat = 16
    let past = (ControlLayout.titleActionTouch - shortestLine) / 2 - ControlLayout.titleActionLift
    #expect(past <= FormLook.page.titleGap)
  }
}
