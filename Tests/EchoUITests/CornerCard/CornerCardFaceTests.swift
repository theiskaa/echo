import CoreGraphics
import Testing

@testable import EchoUI

struct CornerCardFaceTests {
  @Test("off a picture's glass what waits for the person is the filled button, and nothing else is")
  func action() {
    let solid = [CornerCardFace.card, .solid, .line(height: 48)]
    #expect(solid.allSatisfy { $0.action(.offered, isQuiet: false) == .primary })
    #expect(solid.allSatisfy { $0.action(.problem, isQuiet: false) == .quietDefault })
    #expect(solid.allSatisfy { $0.action(.offered, isQuiet: true) == .quiet })
    #expect(CornerCardFace.glass.action(.offered, isQuiet: false) == .quietDefault)
  }
}
