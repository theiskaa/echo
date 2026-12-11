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

  @Test("a clamped settle never passes its stop")
  func neverPasses() {
    let omega = 2 * .pi / response
    let start = SpringSpeed.start(100, from: 0, to: 1, response: response)
    // A spring with no bounce from 0 to 1 handed that speed, sampled over its settle.
    let steps = 0...200
    let positions = steps.map { step -> CGFloat in
      let time = CGFloat(step) / 100
      return 1 + (-1 + (start - omega) * time) * exp(-omega * time)
    }
    #expect(positions.allSatisfy { $0 <= 1 + 0.000_001 })
  }
}
