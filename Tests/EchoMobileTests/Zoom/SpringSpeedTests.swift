import CoreGraphics
import Foundation
import Testing

@testable import EchoMobile

struct SpringSpeedTests {
  private let response: CGFloat = 0.4

  @Test("a speed past ω times the distance is clamped to it")
  func clamped() {
    let most = 2 * .pi / response * 0.5
    #expect(SpringSpeed.start(100, from: 0, to: 0.5, response: response) == most)
    #expect(SpringSpeed.start(-100, from: 0.5, to: 0, response: response) == -most)
    #expect(SpringSpeed.start(1, from: 0, to: 0.5, response: response) == 1)
  }

  @Test("a speed away from the target starts from rest")
  func away() {
    #expect(SpringSpeed.start(-3, from: 0, to: 0.5, response: response) == 0)
  }

  @Test("a spring handed the clamped speed never passes its stop, and handed more it would")
  func neverPasses() {
    let start = SpringSpeed.start(100, from: 0, to: 1, response: response)
    // A spring with no bounce from 0 to 1, sampled over its settle.
    func farthest(speed: CGFloat) -> CGFloat {
      let pace = CriticalSpring.pace(response: response)
      return (0...200)
        .map { 1 + CriticalSpring.step(-1, speed: speed, pace: pace, by: CGFloat($0) / 100).offset }
        .max() ?? .zero
    }
    #expect(farthest(speed: start) <= 1 + 0.000_001)
    #expect(farthest(speed: start * 2) > 1)
  }
}
