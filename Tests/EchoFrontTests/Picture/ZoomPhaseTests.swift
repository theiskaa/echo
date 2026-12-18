import CoreGraphics
import Testing

@testable import EchoFront

struct ZoomPhaseTests {
  private let pinch = PicturePinch(anchor: CGPoint(x: 0.5, y: 0.5), from: 0.5, laidOut: 0.5, shown: 0.5, at: .zero)

  // A settle from half to whole, starting at the speed given.
  private func spring(speed: CGFloat) -> ZoomSettle {
    ZoomSettle(
      fromScale: 1,
      toScale: 2,
      fromOffset: .zero,
      toOffset: .zero,
      speed: speed,
      room: CGSize(width: 800, height: 600),
      response: 0.4
    )
  }

  // A landing at twice the scale, about the middle.
  private var landing: ZoomLanding {
    ZoomLanding(
      pinch,
      at: 1,
      stands: (frame: CGRect(x: 0, y: 0, width: 400, height: 300), shown: CGSize(width: 400, height: 300)),
      scroll: PictureScroll(size: CGSize(width: 800, height: 600), margin: .zero),
      picture: CGSize(width: 400, height: 300),
      coverTop: .zero,
      middle: nil
    )
  }

  @Test("only no zoom is idle, and it has no speed")
  func idle() {
    let idle = ZoomPhase.idle
    let following = ZoomPhase.following(pinch)
    #expect(idle.isIdle)
    #expect(idle.speed(at: 3) == .zero)
    #expect(!following.isIdle)
    #expect(following.speed(at: 3) == .zero)
  }

  @Test("a settle no refresh has stepped goes at the speed it starts at, whenever it is asked")
  func unstepped() {
    let motion = spring(speed: 1)
    let phase = ZoomPhase.settling(landing, motion, began: nil, by: .hand)
    #expect(!phase.isIdle)
    #expect(phase.speed(at: 10) == motion.speed(at: .zero))
    #expect(phase.speed(at: 10) > .zero)
  }

  @Test("a settle under way goes at its spring's speed for the time since it began")
  func stepped() {
    let motion = spring(speed: 1)
    let phase = ZoomPhase.settling(landing, motion, began: 5, by: .typing)
    #expect(abs(phase.speed(at: 5.1) - motion.speed(at: 0.1)) < 1e-9)
    #expect(phase.speed(at: 5.1) != phase.speed(at: 5))
  }

  @Test("a settle's first step begins at the refresh before it, and later steps count from there")
  func firstStep() throws {
    let motion = spring(speed: 1)
    var phase = ZoomPhase.settling(landing, motion, began: nil, by: .hand)
    let stepped = phase.step(at: 10, after: 9.99)
    let first = try #require(stepped)
    #expect(abs(first.now.scale - motion.step(at: 0.01).scale) < 1e-9)
    let steppedOn = phase.step(at: 10.01, after: 10)
    let next = try #require(steppedOn)
    #expect(abs(next.now.scale - motion.step(at: 0.02).scale) < 1e-9)
    var idle = ZoomPhase.idle
    let none = idle.step(at: 10, after: 9.99)
    #expect(none == nil)
  }

  @Test("a settle sent on from one under way takes its speed and drift from the same moment, and none for no settle")
  func velocity() throws {
    let motion = spring(speed: 1)
    let phase = ZoomPhase.settling(landing, motion, began: 5, by: .hand)
    let now = phase.velocity(at: 5.1)
    let drift = try #require(now.drift)
    #expect(abs(now.speed - motion.speed(at: 0.1)) < 1e-9)
    #expect(abs(drift.x - motion.drift(at: 0.1).x) < 1e-9)
    #expect(abs(drift.y - motion.drift(at: 0.1).y) < 1e-9)
    let following = ZoomPhase.following(pinch)
    #expect(following.velocity(at: 5.1).drift == nil)
  }
}
