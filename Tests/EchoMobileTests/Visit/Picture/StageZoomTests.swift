import CoreGraphics
import EchoFront
import Testing

@testable import EchoMobile

struct StageZoomTests {
  private let pinch = PicturePinch(anchor: CGPoint(x: 0.5, y: 0.5), from: 1, laidOut: 1, shown: 1, at: .zero)
  private let room = CGRect(x: 0, y: 0, width: 400, height: 300)

  // A settle from where the picture is laid out to twice that, about the middle.
  private func settle(cut: ZoomCut? = nil) -> StageSettle {
    StageSettle(to: landing(at: 2), at: .zoomed(2), on: spring, by: .hand, cut: cut)
  }

  private var spring: ZoomSettle {
    ZoomSettle(
      fromScale: 1,
      toScale: 2,
      fromOffset: .zero,
      toOffset: .zero,
      speed: 1,
      room: room.size,
      response: 0.4
    )
  }

  private func landing(at zoom: CGFloat) -> ZoomLanding {
    ZoomLanding(
      pinch,
      at: zoom,
      stands: (frame: room, shown: room.size),
      scroll: PictureScroll(size: CGSize(width: 800, height: 600), margin: .zero),
      picture: room.size,
      coverTop: .zero,
      middle: nil
    )
  }

  @Test("only no zoom is idle, and only a settle has where it rests")
  func phases() {
    #expect(StageZoom.idle.isIdle && StageZoom.idle.settle == nil)
    let following = StageZoom.following(StageFollow(pinch: pinch))
    #expect(!following.isIdle && following.settle == nil)
    let settling = StageZoom.settling(settle())
    #expect(!settling.isIdle && settling.settle?.landing == landing(at: 2))
  }

  @Test("a settle goes at the speed it starts at until a refresh steps it, and begins at the refresh before that")
  func begins() {
    var settle = settle()
    #expect(settle.velocity(at: 10).speed == spring.velocity(at: .zero).speed)
    let first = settle.step(at: 10, after: 9.99)
    #expect(abs(first.scale - spring.step(at: 0.01).scale) < 1e-9)
    let next = settle.step(at: 10.01, after: 10)
    #expect(abs(next.scale - spring.step(at: 0.02).scale) < 1e-9)
    #expect(abs(settle.velocity(at: 10.01).speed - spring.velocity(at: 0.02).speed) < 1e-9)
  }

  @Test("a settle and its cut go on from where they showed after refreshes are missed, at the speed they had")
  func missedRefreshes() {
    let cut = ZoomCut(from: 500, speed: .zero, to: room, response: 0.4)
    var (steady, held) = (settle(cut: cut), settle(cut: cut))
    _ = steady.step(at: 0.01, after: .zero)
    _ = held.step(at: 0.01, after: .zero)
    #expect(held.velocity(at: 1).speed == steady.velocity(at: 0.01).speed)
    let (next, after) = (steady.step(at: 0.02, after: 0.01), held.step(at: 1.02, after: 1.01))
    #expect(abs(next.scale - after.scale) < 1e-9)
    #expect(abs((steady.cut?.frame.height ?? .zero) - (held.cut?.frame.height ?? .infinity)) < 1e-9)
  }

  @Test("a settle whose spring is there rests only once the room it cuts the picture to is there too")
  func restsWithItsCut() {
    var alone = settle()
    #expect(alone.step(at: 10, after: .zero).rests)
    var cut = settle(cut: ZoomCut(from: 500, speed: .zero, to: room, response: 8))
    #expect(!cut.step(at: 10, after: 9.9).rests)
    #expect(!cut.step(at: 11.8, after: 10).rests)
    #expect(cut.step(at: 60, after: 11.8).rests)
  }

  @Test("a settle sent on begins again at the next refresh, what zooms it and what it waits for as they were")
  func aimsAgain() {
    let waits = ZoomWaits.settling(at: .zero, typing: true, roomComing: true, pastFit: true)
    var settle = StageSettle(to: landing(at: 2), at: .zoomed(2), on: spring, by: .typing, waits: waits)
    _ = settle.step(at: 1, after: 0.99)
    settle.aim(at: landing(at: 1.5), on: spring, cut: nil)
    #expect(settle.began == nil && settle.landing == landing(at: 1.5))
    #expect(settle.mover == .typing && settle.waits == waits)
  }

  @Test("only a pinch that began with the picture filling the glass asks to leave it, never a scroll with ⌘")
  func leaves() {
    let small = CGFloat(0.5)
    var hand = PinchHand(landed: .zero, left: nil)
    _ = hand.ask(small, at: .zero, speed: .zero, now: .zero)
    let pinched = StageFollow(pinch: pinch, hand: hand)
    let scrolled = StageFollow(pinch: pinch)
    #expect(pinched.leaves(fit: 1))
    #expect(!pinched.leaves(fit: 0.7))
    #expect(!scrolled.leaves(fit: 1))
  }
}
