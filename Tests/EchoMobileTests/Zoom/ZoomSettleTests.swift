import CoreGraphics
import Testing

@testable import EchoMobile

struct ZoomSettleTests {
  private func settle(speed: CGFloat = 0) -> ZoomSettle {
    ZoomSettle(
      fromScale: 2,
      toScale: 1,
      fromOffset: CGPoint(x: 100, y: 40),
      toOffset: CGPoint(x: 20, y: 0),
      speed: speed,
      response: 0.4
    )
  }

  @Test("a settle starts where the zoom was let go")
  func startsWhereLetGo() {
    let motion = settle()
    let start = motion.step(at: 0)
    #expect(start.scale == 2)
    #expect(start.offset == CGPoint(x: 100, y: 40))
    #expect(!start.rests)
  }

  @Test("a settle comes to rest exactly where it rests, and says so")
  func restsAtTarget() {
    let motion = settle()
    let end = motion.step(at: 2)
    #expect(end.rests)
    #expect(end.scale == 1)
    #expect(end.offset == CGPoint(x: 20, y: 0))
  }

  @Test("a settle never passes its target on the way, nor first moves away, at any speed it is handed")
  func neverPasses() {
    for speed in [0, -1, -5, -40, 40] as [CGFloat] {
      var last: CGFloat = 2
      for step in 0...30 {
        let motion = settle(speed: speed)
        let scale = motion.step(at: CGFloat(step) / 30).scale
        #expect(scale >= 1)
        #expect(scale <= last)
        last = scale
      }
    }
  }

  @Test("a settle tells how fast its scale grows at any moment, as a share of itself a second")
  func tellsItsSpeed() {
    let motion = settle(speed: -1)
    let moment: CGFloat = 0.0001
    for time in [0.02, 0.1, 0.3] as [CGFloat] {
      let before = motion.step(at: time - moment).scale
      let after = motion.step(at: time + moment).scale
      let grows = (after - before) / (2 * moment) / motion.step(at: time).scale
      #expect(abs(motion.speed(at: time) - grows) < 0.001)
    }
    #expect(abs(motion.speed(at: 2)) < 0.000_001)
  }

  @Test("a settle starts at the speed it is handed, so one sent on keeps the speed the one before had")
  func startsAtItsSpeed() {
    let shrinking = settle(speed: -1)
    #expect(abs(shrinking.speed(at: 0) + 1) < 0.000_001)
    let first = ZoomSettle(fromScale: 1, toScale: 2, fromOffset: .zero, toOffset: .zero, speed: 0, response: 0.4)
    let now = first.step(at: 0.1)
    let sentOn = ZoomSettle(
      fromScale: now.scale,
      toScale: 4,
      fromOffset: now.offset,
      toOffset: .zero,
      speed: first.speed(at: 0.1),
      response: 0.4
    )
    #expect(abs(sentOn.speed(at: 0) - first.speed(at: 0.1)) < 0.000_001)
  }

  @Test("a settle handed a speed is farther along early than one handed none")
  func speedCarries() {
    let quick = settle(speed: -3)
    let still = settle()
    #expect(quick.step(at: 0.05).scale < still.step(at: 0.05).scale)
  }
}
