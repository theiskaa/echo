import CoreGraphics
import Testing

@testable import EchoMobile

struct PinchOutTests {
  @Test(
    "a pinch leaves full screen from the picture that fills the glass, asked well smaller, and never from a zoom",
    arguments: [(1, 0.7, true), (1.004, 0.79, true), (1, 0.85, false), (2, 0.5, false)] as [(CGFloat, CGFloat, Bool)]
  )
  func leaves(from: CGFloat, asked: CGFloat, leaves: Bool) {
    #expect(PinchOut.leaves(from: from, asked: asked, fit: 1) == leaves)
  }
}
