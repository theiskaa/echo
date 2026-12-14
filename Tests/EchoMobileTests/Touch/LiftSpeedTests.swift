import CoreGraphics
import Testing

@testable import EchoMobile

struct LiftSpeedTests {
  // Fingers moving `step` points down every 10 ms from zero, for `frames` samples.
  private func moving(by step: CGFloat, frames: Int) -> LiftSpeed {
    var speed = LiftSpeed()
    for frame in 0...frames {
      speed.add(FingerSample(point: CGPoint(x: 0, y: step * CGFloat(frame)), time: .milliseconds(10 * frame)))
    }
    return speed
  }

  @Test("fingers lifting as they move lift at the speed of their last samples")
  func steady() {
    let moved = moving(by: 8, frames: 12)
    let speed = moved.speed(at: .milliseconds(120))
    #expect(abs(speed.y - 800) < 1)
    #expect(speed.x == 0)
  }

  @Test("fingers that paused before lifting lift slower, and fingers that rested a whole window lift still")
  func paused() {
    let speed = moving(by: 8, frames: 12)
    #expect(speed.speed(at: .milliseconds(145)).y < 500)
    #expect(speed.speed(at: .milliseconds(171)) == .zero)
  }

  @Test("a fast flick after a slow start lifts at its fast end")
  func flickAfterSlowStart() {
    var speed = moving(by: 1, frames: 10)
    for frame in 11...15 {
      let point = CGPoint(x: 0, y: 10 + 20 * CGFloat(frame - 10))
      speed.add(FingerSample(point: point, time: .milliseconds(10 * frame)))
    }
    #expect(abs(speed.speed(at: .milliseconds(150)).y - 2_000) < 1)
  }

  @Test("fingers with no samples lift still")
  func none() {
    let none = LiftSpeed()
    #expect(none.speed(at: .seconds(1)) == .zero)
  }

  @Test("a flick after a long pause is measured over the window, not the pause")
  func flickAfterPause() {
    var speed = LiftSpeed()
    speed.add(FingerSample(point: .zero, time: .zero))
    speed.add(FingerSample(point: CGPoint(x: 0, y: 10), time: .milliseconds(2_010)))
    speed.add(FingerSample(point: CGPoint(x: 0, y: 20), time: .milliseconds(2_020)))
    #expect(abs(speed.speed(at: .milliseconds(2_020)).y - 400) < 1)
  }

  @Test("a lift told before the fingers' last sample counts from that sample")
  func lateSample() {
    let moved = moving(by: 8, frames: 12)
    let early = moved.speed(at: .milliseconds(60))
    #expect(abs(early.y - 800) < 1)
  }
}
