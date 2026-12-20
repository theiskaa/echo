import CoreGraphics
import Testing

@testable import EchoMobile

struct PanTravelTests {
  @Test("a pan's steps add up to its whole translation, and the next pan starts from nothing")
  func steps() {
    var travel = PanTravel()
    #expect(travel.step(to: CGPoint(x: 1, y: -22), began: true) == CGPoint(x: 1, y: -22))
    #expect(travel.step(to: CGPoint(x: 3, y: -111), began: false) == CGPoint(x: 2, y: -89))
    #expect(travel.step(to: CGPoint(x: 3, y: -111), began: false) == .zero)
    #expect(travel.step(to: CGPoint(x: 0, y: 6), began: true) == CGPoint(x: 0, y: 6))
  }
}
