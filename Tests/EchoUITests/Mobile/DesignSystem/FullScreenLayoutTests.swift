import SwiftUI
import Testing

@testable import EchoUI

struct FullScreenLayoutTests {
  @Test("a side's handle is whole at the edge, and out of sight before the side stands in its place")
  func handleGivesWay() {
    #expect(FullScreenLayout.handleInk(come: 0) == 1)
    #expect(FullScreenLayout.handleInk(come: FullScreenLayout.handleGone) == 0)
    // A spring takes the side a little past its place, and past the edge as it goes back.
    #expect(FullScreenLayout.handleInk(come: 1.1) == 0)
    #expect(FullScreenLayout.handleInk(come: -0.1) == 1)
  }
}
