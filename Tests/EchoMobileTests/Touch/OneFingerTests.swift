import CoreGraphics
import Testing

@testable import EchoMobile

/// One finger's stroke on the pad, decided from its samples on a clock the test moves.
struct OneFingerTests {
  private let origin = CGPoint(x: 200, y: 300)

  @Test("a still lift within the tap time taps, its little drift previewed and taken back")
  func stillLiftTaps() {
    var finger = landed(.free)
    let drift = finger.moved([sample(2, 1, at: 30)])
    let lift = finger.lifted(sample(2, 1, at: 120), cancelled: false)
    #expect(drift.count == 1)
    #expect(lift == [.withdraw, .tap])
    #expect(finger.deadline == nil)
  }

  @Test("a finger past the slack whose samples agree moves soon, keeping all it travelled, and never taps")
  func agreeingMoveIsQuick() {
    var finger = landed(.free)
    let early = finger.moved([sample(4, 0, at: 10), sample(8, 0, at: 18)])
    let soon = finger.moved([sample(12, 0, at: 26)])
    let lift = finger.lifted(sample(12, 0, at: 60), cancelled: false)
    #expect(!early.contains { if case .moveBegan = $0 { true } else { false } })
    #expect(soon.last == .moveBegan(CGPoint(x: 12, y: 0)))
    #expect(lift == [.ended])
  }

  @Test("a finger past the slack whose samples disagree waits out the settle, then a wake moves it")
  func disagreeingWaits() {
    var finger = landed(.free)
    _ = finger.moved([sample(6, 0, at: 10), sample(3, 5, at: 30)])
    #expect(finger.deadline == OneFinger.settle)
    #expect(finger.woke(at: .milliseconds(40)).isEmpty)
    #expect(finger.woke(at: OneFinger.settle) == [.moveBegan(CGPoint(x: 3, y: 5))])
  }

  @Test("a finger resting still for the hold time presses, then its moves carry the press")
  func restPresses() {
    var finger = landed(.free)
    #expect(finger.deadline == OneFinger.holdTime)
    #expect(finger.woke(at: OneFinger.holdTime) == [.press])
    let moved = finger.moved([sample(10, 0, at: 420)])
    #expect(moved.count == 1)
    #expect(finger.lifted(sample(10, 0, at: 500), cancelled: false) == [.ended])
  }

  @Test("a second finger before the stroke is decided takes the preview back and nothing goes, and after ends it")
  func joinedEnds() {
    var deciding = landed(.free)
    _ = deciding.moved([sample(3, 0, at: 10)])
    #expect(deciding.joined() == [.withdraw])
    #expect(deciding.lifted(sample(3, 0, at: 80), cancelled: false).isEmpty)
    var moving = landed(.free)
    _ = moving.moved([sample(20, 0, at: 60)])
    #expect(moving.joined() == [.ended])
  }

  @Test("a cancelled touch takes its preview back and taps nothing")
  func cancelledTapsNothing() {
    var finger = landed(.free)
    _ = finger.moved([sample(1, 0, at: 10)])
    #expect(finger.lifted(sample(1, 0, at: 50), cancelled: true) == [.withdraw])
  }

  @Test("a still finger that lifts after the tap time and before the hold sends nothing")
  func lateStillLiftIsNothing() {
    var finger = landed(.free)
    #expect(finger.lifted(sample(0, 0, at: 300), cancelled: false).isEmpty)
  }

  @Test("an armed finger that rests is prepared, a move past the commit distance commits, and a still lift taps soon")
  func armedPrepares() {
    var finger = landed(.armed)
    #expect(finger.deadline == OneFinger.rest)
    #expect(finger.woke(at: OneFinger.rest) == [.prepared])
    #expect(finger.moved([sample(2, 0, at: 170)]).isEmpty)
    let committed = finger.moved([sample(6, 0, at: 190)])
    #expect(committed.count == 1)
    var tapping = landed(.armed)
    _ = tapping.woke(at: OneFinger.rest)
    #expect(tapping.lifted(sample(0, 0, at: 200), cancelled: false) == [.tap])
    var late = landed(.armed)
    _ = late.woke(at: OneFinger.rest)
    #expect(late.lifted(sample(0, 0, at: 300), cancelled: false) == [.ended])
  }

  @Test("a returning finger never presses on its own")
  func regripNeverPresses() {
    var finger = landed(.regrip)
    #expect(finger.deadline == nil)
    #expect(finger.woke(at: .seconds(1)).isEmpty)
  }

  @Test("a moving finger that comes to rest holds the pointer through its wobble, and its next move goes whole")
  func restHoldsStill() {
    var finger = landed(.free)
    _ = finger.moved([sample(20, 0, at: 60)])
    let rested = finger.moved([sample(20, 0, at: 80), sample(20, 0, at: 120)])
    let wobble = finger.moved([sample(20.3, 0, at: 140), sample(19.8, 0.2, at: 160), sample(20.2, 0, at: 180)])
    let onward = finger.moved([sample(23, 0, at: 200)])
    #expect(rested.isEmpty)
    #expect(wobble.isEmpty)
    guard case .moved(let motion) = onward.first else {
      Issue.record("the onward move moved nothing")
      return
    }
    #expect(onward.count == 1)
    #expect(abs(motion.travel.x - 3) < 0.0001 && abs(motion.travel.y) < 0.0001)
    // Its speed is read over the rest, far below its last step's 150 points a second.
    #expect(motion.speed < 50)
    #expect(finger.lifted(sample(23.2, 0, at: 260), cancelled: false) == [.ended])
  }

  @Test("a finger that went past the slack and came back within it never taps, and never presses")
  func outAndBackNeverTaps() {
    var finger = landed(.free)
    _ = finger.moved([sample(12, 0, at: 16), sample(0, 0, at: 33)])
    #expect(finger.lifted(sample(0, 0, at: 80), cancelled: false) == [.withdraw])
    var resting = landed(.free)
    _ = resting.moved([sample(12, 0, at: 16), sample(0, 0, at: 33)])
    #expect(resting.deadline == OneFinger.settle)
    #expect(resting.woke(at: OneFinger.holdTime) == [.moveBegan(.zero)])
    #expect(resting.lifted(sample(0, 0, at: 500), cancelled: false) == [.ended])
  }

  private func landed(_ role: OneFinger.Role) -> OneFinger {
    var finger = OneFinger()
    finger.landed(sample(0, 0, at: 0), as: role)
    return finger
  }

  private func sample(_ x: CGFloat, _ y: CGFloat, at milliseconds: Int) -> FingerSample {
    FingerSample(point: CGPoint(x: origin.x + x, y: origin.y + y), time: .milliseconds(milliseconds))
  }
}
