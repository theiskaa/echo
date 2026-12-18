import CoreGraphics
import EchoFront
import Foundation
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

  @Test(
    "a steady pinch lets go at its own speed, and lands on the same zoom, whether the trackpad sent three steps or six"
  )
  func speedOverTime() {
    // 50 ms closing at 4.2 in log zoom a second, let go at 150% where Fit is 50%.
    let landings = [3, 6].map { count in
      var reading = PinchReading(at: 0)
      let gap = 0.05 / Double(count)
      for step in 1...count {
        reading.step(exp(-4.2 * gap) - 1, at: gap * Double(step))
      }
      let speed = reading.speed(liftedAt: 0.05)
      #expect(abs(speed + 4.2) < 0.0001)
      return PictureZoom.landing(1.5, speed: speed, fit: 0.5, restsBetween: true)
    }
    #expect(landings[0] == landings[1])
  }
}
