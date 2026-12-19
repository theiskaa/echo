import CoreGraphics
import Testing

@testable import EchoMobile

struct PointerSpeedTests {
  private let landed = Duration.seconds(20)

  @Test("a finger's speed starts from rest as it lands, so its first reading counts only in part")
  func startsFromRest() {
    var speed = PointerSpeed()
    speed.landed(at: landed)
    let first = speed.read(1_000, at: landed + .milliseconds(16))
    #expect(first > 0)
    #expect(first < 300)
  }

  @Test("a reading that jumps for one touch moves the speed only part of the way, and it settles back")
  func jumpSmoothed() {
    var speed = PointerSpeed()
    speed.landed(at: landed)
    var time = landed
    var steady: CGFloat = .zero
    for _ in 1...60 {
      time += .milliseconds(8)
      steady = speed.read(200, at: time)
    }
    #expect(abs(steady - 200) < 1)
    time += .milliseconds(8)
    let jumped = speed.read(2_000, at: time)
    #expect(jumped < 500)
    time += .milliseconds(8)
    #expect(speed.read(200, at: time) < jumped)
  }

  @Test("a speed held for a few times its memory is reached")
  func heldSpeedReached() {
    var speed = PointerSpeed()
    speed.landed(at: landed)
    let reached = speed.read(800, at: landed + PointerSpeed.memory * 5)
    #expect(abs(reached - 800) < 800 * 0.01)
  }
}
