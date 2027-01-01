import SwiftUI
import Testing

@testable import EchoUI

struct FullScreenLayoutTests {
  @Test("a side stays at the thumb as typed text comes to the glass's foot, but where it would reach it")
  func sideOverStrip() {
    let clean = FullScreenLayout.top(of: [300], in: 700)
    #expect(FullScreenLayout.top(of: [300], in: 700, over: 100) == clean)
    #expect(FullScreenLayout.top(of: [300], in: 700, over: 200) == 200)
  }

  @Test("both sides of full screen start at one height")
  func sidesLevel() {
    // Upright and sideways: the taller side stands where it would alone, and the shorter starts there too.
    for (room, tall) in [(CGFloat(800), CGFloat(430)), (354, 300)] {
      let level = FullScreenLayout.top(of: [tall, 120], in: room)
      #expect(level == FullScreenLayout.top(of: [tall], in: room))
      #expect(level == FullScreenLayout.top(of: [120, tall], in: room))
    }
  }

  @Test("a side's handle is whole at the edge, and out of sight before any of the side is in sight")
  func handleGivesWay() {
    let travel = FullScreenLayout.travel([.leading: 60])
    #expect(FullScreenLayout.handleInk(come: 0, travel: travel) == 1)
    #expect(FullScreenLayout.handleInk(come: 1 - 60 / travel, travel: travel) == 0)
    // A spring takes the side a little past its place, and past the edge as it goes back.
    #expect(FullScreenLayout.handleInk(come: 1.1, travel: travel) == 0)
    #expect(FullScreenLayout.handleInk(come: -0.1, travel: travel) == 1)
  }
}
