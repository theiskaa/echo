import SwiftUI
import Testing

@testable import EchoUI

struct LeastCapsuleTests {
  @Test("a mark narrower than a control takes a touch as wide as it is tall, about its middle")
  func narrowMark() {
    let mark = CGRect(x: 100, y: 0, width: 16, height: 36)
    let touch = LeastCapsule(least: 36)
      .inset(by: -6)
      .path(in: mark)
      .boundingRect
    #expect(touch == CGRect(x: 84, y: -6, width: 48, height: 48))
  }

  @Test("a mark wider than the least keeps its own width, grown by the inset")
  func wideMark() {
    let mark = CGRect(x: 0, y: 0, width: 60, height: 36)
    let touch = LeastCapsule(least: 36)
      .inset(by: -6)
      .path(in: mark)
      .boundingRect
    #expect(touch == CGRect(x: -6, y: -6, width: 72, height: 48))
  }
}
