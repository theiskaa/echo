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

  @Test("the talk's card goes with the finger between its two places, and is held back past either")
  func talkFollows() {
    #expect(FullScreenLayout.talkOffset(dragged: -300, from: .bottom, way: 600) == -300)
    #expect(FullScreenLayout.talkOffset(dragged: 300, from: .top, way: 600) == 300)
    for (dragged, edge) in [(CGFloat(50), TalkEdge.bottom), (-50, .top)] {
      let past = FullScreenLayout.talkOffset(dragged: dragged, from: edge, way: 600)
      #expect(past != 0 && abs(past) < abs(dragged))
    }
    #expect(abs(FullScreenLayout.talkOffset(dragged: -700, from: .bottom, way: 600)) < 700)
  }

  @Test("the talk's card goes to the other edge where it is thrown there, and back where it is only nudged")
  func talkLands() {
    #expect(FullScreenLayout.talkLands(thrown: -400, from: .bottom, way: 600) == .top)
    #expect(FullScreenLayout.talkLands(thrown: 400, from: .top, way: 600) == .bottom)
    #expect(FullScreenLayout.talkLands(thrown: -40, from: .bottom, way: 600) == .bottom)
    #expect(FullScreenLayout.talkLands(thrown: 400, from: .bottom, way: 600) == .bottom)
    #expect(FullScreenLayout.talkLands(thrown: -400, from: .top, way: 600) == .top)
  }
}
