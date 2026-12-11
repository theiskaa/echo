import CoreGraphics
import Testing

@testable import EchoMobile

struct StagePinchTests {
  @Test("a pinch follows the fingers from the size it began at, as they spread since it began")
  func follows() {
    let pinch = StagePinch(anchor: .zero, from: 0.5, spread: 1.1, laidOut: 0.25, shown: 0.5, at: .zero)
    #expect(pinch.asked(at: 1.1) == 0.5)
    #expect(abs(pinch.asked(at: 2.2) - 1) < 0.000_001)
    #expect(pinch.scale(for: 1) == 4)
  }
}
