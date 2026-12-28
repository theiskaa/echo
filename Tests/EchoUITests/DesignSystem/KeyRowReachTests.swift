import SwiftUI
import Testing

@testable import EchoUI

struct KeyRowReachTests {
  @Test("the arrows and the Keyboard key each take 44 pt of a finger on a phone, with nothing between them")
  func bothTakeAFinger() {
    // A cell as wide as a tool's on a phone 402 pt wide, whose row ends at the window's margin.
    let cell: CGFloat = 38
    let tools = [KeyRowKey.arrows, .keyboard]
    let arrows = KeyRowReach.of(.arrows, in: tools, atEdge: true)
      .room(CGRect(x: .zero, y: .zero, width: cell, height: 44))
    let keyboard = KeyRowReach.of(.keyboard, in: tools, atEdge: true)
      .room(CGRect(x: cell, y: .zero, width: cell, height: 44))
    #expect(arrows.width >= 44)
    #expect(keyboard.width >= 44)
    #expect(arrows.maxX == keyboard.minX)
    #expect(arrows.contains(CGPoint(x: cell, y: 10)))
  }

  @Test("a tool that stands alone, or in a card of others, takes a finger in its cell alone")
  func others() {
    #expect(KeyRowReach.of(.arrows, in: [.arrows], atEdge: true) == KeyRowReach())
    #expect(KeyRowReach.of(.keyboard, in: [.more, .arrows, .keyboard], atEdge: true) == KeyRowReach())
  }
}
