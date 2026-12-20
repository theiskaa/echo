import EchoWire
import Testing

@testable import EchoHost

struct RepeatReadTests {
  @Test("macOS's own default reads as half a second, then every 83.333 ms")
  func standard() {
    #expect(RepeatRead.pace(delay: 0.5, interval: 1.0 / 12) == .standard)
  }

  @Test(
    "a reading of no time, none at all, or past a minute is off, never the fastest pace",
    arguments: [
      (0.0, 0.03), (0.5, 0.0), (-1.0, 0.03), (0.5, -0.03), (.nan, 0.03), (0.5, .infinity), (4_500.0, 0.03),
      (0.5, 61.0),
    ]
  )
  func off(delay: Double, interval: Double) {
    #expect(RepeatRead.pace(delay: delay, interval: interval) == .off)
  }

  @Test("a reading quicker than the wire carries is held to its shortest, a millisecond")
  func heldToTheShortest() throws {
    let pace = RepeatRead.pace(delay: 0.0001, interval: 0.0002)
    #expect(pace.delayMicroseconds == 1_000)
    #expect(pace.intervalMicroseconds == 1_000)
  }
}
