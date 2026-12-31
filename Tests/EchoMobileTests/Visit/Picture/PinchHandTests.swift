import CoreGraphics
import Testing

@testable import EchoMobile

struct PinchHandTests {
  private let landed = CGPoint(x: 100, y: 100)

  // Fingers that spread by half and moved 40 points before their pinch was let through at 0.
  private func hand(at speed: CGFloat = 0) -> PinchHand {
    let left = PinchCatchUp(
      spread: 1.5,
      travel: CGPoint(x: 40, y: .zero),
      speed: speed,
      at: .zero,
      lengths: 0.1...0.2
    )
    return PinchHand(landed: landed, left: left)
  }

  @Test("what the fingers did before they were let through shows bit by bit, and all of it once it caught up")
  func catchesUp() {
    var hand = hand()
    let moved = CGPoint(x: 140, y: 100)
    let first = hand.ask(1.5, at: moved, speed: 0, now: .zero)
    #expect(abs(first.spread - 1) < 1e-9 && abs(first.at.x - landed.x) < 1e-9)
    let half = hand.ask(1.5, at: moved, speed: 0, now: 0.1)
    #expect(half.spread > 1 && half.spread < 1.5)
    #expect(hand.left != nil)
    let last = hand.ask(1.5, at: moved, speed: 0, now: 0.2)
    #expect(last.spread == 1.5 && last.at == moved)
    #expect(hand.left == nil)
  }

  @Test("fingers with nothing to catch up show all they ask for, and keep where they landed")
  func nothingLeft() {
    var hand = PinchHand(landed: landed, left: nil)
    let shown = hand.ask(1.2, at: .zero, speed: 3, now: .zero)
    #expect(shown.spread == 1.2 && shown.at == .zero)
    #expect(hand.landed == landed && hand.spread == 1.2 && hand.at == .zero && hand.speed == 3)
  }
}
