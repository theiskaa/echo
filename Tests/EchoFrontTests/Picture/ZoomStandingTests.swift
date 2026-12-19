import CoreGraphics
import Testing

@testable import EchoFront

struct ZoomStandingTests {
  @Test("at Fit, Fit shows chosen, Zoom Out goes nowhere and Zoom In does")
  func atFit() {
    let standing = ZoomStanding(.fit, fit: 0.4)
    #expect(standing == ZoomStanding.fit)
    #expect(standing.scale == .fit)
    #expect(!standing.between)
    #expect(standing.zoomsIn)
    #expect(!standing.zoomsOut)
  }

  @Test("at 100%, or a hair off it, 100% shows chosen and both ways zoom")
  func atActual() {
    for value: CGFloat in [1, 1.004, 0.996] {
      let standing = ZoomStanding(.zoomed(value), fit: 0.4)
      #expect(standing == ZoomStanding(scale: .actual, between: false, zoomsIn: true, zoomsOut: true))
    }
  }

  @Test("between the stops, or past 100%, neither shows chosen")
  func between() {
    for value: CGFloat in [0.7, 1.3] {
      let standing = ZoomStanding(.zoomed(value), fit: 0.4)
      #expect(standing == ZoomStanding(scale: .actual, between: true, zoomsIn: true, zoomsOut: true))
    }
  }

  @Test("at the most Zoom In goes nowhere, and where Fit is the most neither way does")
  func atMost() {
    #expect(!ZoomStanding(.zoomed(2), fit: 0.4).zoomsIn)
    #expect(ZoomStanding(.zoomed(2), fit: 0.4).zoomsOut)
    let small = ZoomStanding(.fit, fit: 2.5)
    #expect(!small.zoomsIn)
    #expect(!small.zoomsOut)
  }
}
