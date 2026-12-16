import CoreGraphics
import Testing

@testable import EchoApp

/// How a trackpad's pinch is read step by step: how far it spread, and how fast it goes as it lifts.
struct PinchReadingTests {
  @Test("each step grows the spread by its share, so a pinch out and back in ends where it began")
  func spread() {
    var reading = PinchReading(at: 0)
    reading.step(0.25, at: 0.01)
    reading.step(0.2, at: 0.02)
    #expect(abs(reading.spread - 1.5) < 0.0001)
    reading.step(-1 / 3, at: 0.03)
    #expect(abs(reading.spread - 1) < 0.0001)
  }

  @Test("a quick pinch lifts with its speed, in log zoom a second, and one that rested first lifts with none")
  func speed() {
    var reading = PinchReading(at: 0)
    for step in 1...5 {
      reading.step(0.1, at: Double(step) * 0.01)
    }
    let quick = reading.speed(liftedAt: 0.06)
    #expect(quick > 0)
    #expect(quick <= log(1.1) / 0.01 + 0.0001)
    #expect(reading.speed(liftedAt: 0.5) == 0)
    reading.step(0.1, at: 1)
    #expect(reading.speed(liftedAt: 1.01) == 0)
  }
}
