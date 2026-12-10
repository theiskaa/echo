import Testing

@testable import EchoMobile

struct PointerAccelerationTests {
  @Test("below the slowest speed the gain is one")
  func slow() {
    #expect(PointerAcceleration.gain(speed: 0) == 1)
    #expect(PointerAcceleration.gain(speed: 150) == 1)
  }

  @Test("the gain grows with speed in a straight line and stops at three")
  func fast() {
    #expect(PointerAcceleration.gain(speed: 675) == 2)
    #expect(PointerAcceleration.gain(speed: 1_200) == 3)
    #expect(PointerAcceleration.gain(speed: 5_000) == 3)
  }
}
