import CoreGraphics
import EchoWire
import Testing

@testable import EchoMobile

struct ScrollMappingTests {
  @Test("a trackpad's pan sends points with its phases")
  func trackpad() {
    let began = ScrollMapping.trackpad(CGPoint(x: 1.234, y: -5.678), phase: .began)
    #expect(began == Scroll(dx: 123, dy: -568, lines: false, phase: .began, momentum: .none))
    let ended = ScrollMapping.trackpad(.zero, phase: .ended)
    #expect(ended == Scroll(dx: 0, dy: 0, lines: false, phase: .ended, momentum: .none))
  }

  @Test("a wheel's step sends lines, and points while the points of a notch aren't known")
  func wheel() {
    let lines = ScrollMapping.wheel(CGPoint(x: 0, y: -30), pointsPerNotch: 10)
    #expect(lines == Scroll(dx: 0, dy: -300, lines: true, phase: .none, momentum: .none))
    let points = ScrollMapping.wheel(CGPoint(x: 0, y: -30), pointsPerNotch: nil)
    #expect(points == Scroll(dx: 0, dy: -3_000, lines: false, phase: .none, momentum: .none))
  }
}
