import CoreGraphics
import Testing

@testable import EchoMobile

/// A finger's rest on the pad, on a clock the test moves.
struct FingerRestTests {
  private let origin = CGPoint(x: 100, y: 100)

  @Test("a finger still moving passes every step")
  func movingPasses() {
    var rest = began()
    var moved = CGPoint.zero
    for step in 1...10 {
      let kept = rest.moved(by: CGPoint(x: 0.2, y: 0), to: sample(0.2 * CGFloat(step), 0, at: step * 8))
      moved.x += kept?.travel.x ?? 0
    }
    #expect(abs(moved.x - 2) < 0.0001)
  }

  @Test("a finger that rested wobbles within the margin and moves nothing")
  func wobbleHeld() {
    var rest = began()
    _ = rest.moved(by: .zero, to: sample(0, 0, at: 60))
    let wobbles = [(0.3, 70), (-0.2, 80), (0.4, 90), (0.0, 100)]
      .map { x, time in rest.moved(by: CGPoint(x: x, y: 0), to: sample(x, 0, at: time)) }
    #expect(wobbles.allSatisfy { $0 == nil })
    #expect(abs(rest.wobble - 0.4) < 0.0001)
  }

  @Test("a resting finger going past the margin moves by all it went since the pointer last moved, over all that time")
  func breakoutWhole() {
    var rest = began()
    _ = rest.moved(by: .zero, to: sample(0, 0, at: 60))
    _ = rest.moved(by: CGPoint(x: 0.3, y: 0), to: sample(0.3, 0, at: 70))
    _ = rest.moved(by: CGPoint(x: 0.1, y: 0), to: sample(0.4, 0, at: 80))
    let out = rest.moved(by: CGPoint(x: 0.3, y: 0.1), to: sample(0.7, 0.1, at: 90))
    #expect(out.map { abs($0.travel.x - 0.7) < 0.0001 && abs($0.travel.y - 0.1) < 0.0001 } == true)
    #expect(out?.span == .milliseconds(90))
  }

  @Test("slow motion builds up past the margin and all of it gets through")
  func slowGetsThrough() {
    var rest = began()
    var moved: CGFloat = 0
    // Five points a second, a twentieth of a point every ten milliseconds, for two seconds.
    for step in 1...200 {
      let x = 0.05 * CGFloat(step)
      moved += rest.moved(by: CGPoint(x: 0.05, y: 0), to: sample(x, 0, at: step * 10))?.travel.x ?? 0
    }
    #expect(moved > 10 - FingerRest.margin - 0.0001)
    #expect(moved <= 10 + 0.0001)
  }

  private func began() -> FingerRest {
    var rest = FingerRest()
    rest.began(at: sample(0, 0, at: 0))
    return rest
  }

  private func sample(_ x: CGFloat, _ y: CGFloat, at milliseconds: Int) -> FingerSample {
    FingerSample(point: CGPoint(x: origin.x + x, y: origin.y + y), time: .milliseconds(milliseconds))
  }
}
