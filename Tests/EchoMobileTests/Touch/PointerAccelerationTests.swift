import CoreGraphics
import Testing

@testable import EchoMobile

struct PointerAccelerationTests {
  @Test("below the slowest speed the gain is one")
  func slow() {
    #expect(PointerAcceleration.gain(speed: 0) == 1)
    #expect(PointerAcceleration.gain(speed: 150) == 1)
  }

  @Test(
    "a slow finger's travel moves the pointer one and a half of the Mac's points a point, a fast one's three times that"
  )
  func travel() {
    #expect(PointerAcceleration.travel(CGPoint(x: 10, y: -4), speed: 0) == CGPoint(x: 15, y: -6))
    #expect(PointerAcceleration.travel(CGPoint(x: 10, y: -4), speed: 5_000) == CGPoint(x: 45, y: -18))
  }

  @Test("the gain grows with speed in a straight line and stops at three")
  func fast() {
    #expect(PointerAcceleration.gain(speed: 675) == 2)
    #expect(PointerAcceleration.gain(speed: 1_200) == 3)
    #expect(PointerAcceleration.gain(speed: 5_000) == 3)
  }
}
