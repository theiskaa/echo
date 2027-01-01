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

  @Test(
    "a pinch shows the picture smaller from the first, no smaller than where letting go leaves, and never from a zoom",
    arguments: [(1, 1, 1), (1, 0.9, 0.94), (1, 0.8, 0.88), (1, 0.3, 0.88), (2, 0.9, 1)]
      as [(CGFloat, CGFloat, CGFloat)]
  )
  func shows(from: CGFloat, asked: CGFloat, shown: CGFloat) {
    #expect(abs(PinchOut.shown(from: from, asked: asked, fit: 1) - shown) < 0.0001)
  }

  @Test("a pinch begun on a picture that shows smaller shows it at the same size", arguments: [0.88, 0.94, 1, 1.5])
  func asks(shown: CGFloat) {
    let asked = PinchOut.asked(shown: shown, fit: 1)
    #expect(abs(PinchOut.shown(from: asked, asked: asked, fit: 1) - min(shown, 1)) < 0.0001)
  }
}
