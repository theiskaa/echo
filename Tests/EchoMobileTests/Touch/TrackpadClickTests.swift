import CoreGraphics
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

/// One finger's tap and the strokes after it in Trackpad mode, from what the fingers' gestures read down to what goes
/// to the Mac, carried out as the stage carries them.
@MainActor
struct TrackpadClickTests {
  private let picture = CGSize(width: 1000, height: 500)
  private let landed = CGPoint(x: 100, y: 100)

  @Test("a tap then a finger moving soon after clicks once and only moves the pointer, never dragging what it clicked")
  func tapThenMoveOnlyMoves() throws {
    let (input, sent) = StageInput.controlling()
    input.touchMode = .trackpad
    var fingers = FingerGestures()
    tap(&fingers, input, landing: .zero, lifting: .milliseconds(80))
    let lands = Duration.milliseconds(200)
    _ = fingers.landed(at: lands)
    input.fingerLanded(at: lands)
    for step in 1...6 {
      let time = lands + .milliseconds(60 + 16 * step)
      fingers.travelled(by: CGPoint(x: 12, y: 0), at: time)
      carry(fingers.pointerPanned(by: CGPoint(x: 12, y: 0), at: time), input, at: time)
    }
    let lifts = lands + .milliseconds(200)
    carry(fingers.pointerPanEnded(by: .zero, cancelled: false, at: lifts), input, at: lifts)
    fingers.lifted(at: lifts)
    let clicks = sent.all.compactMap { if case .click(let click) = $0 { click } else { nil } }
    #expect(clicks.map(\.down) == [true, false])
    #expect(clicks.map(\.count) == [1, 1])
    let moves = sent.all.compactMap { if case .pointer(let pointer) = $0 { pointer } else { nil } }
    #expect(moves.count > 1)
    #expect(moves.allSatisfy { $0.buttons.isEmpty })
  }

  @Test("two taps then a finger moving still leave no button down, the second tap a double click")
  func doubleTapThenMoveOnlyMoves() throws {
    let (input, sent) = StageInput.controlling()
    input.touchMode = .trackpad
    var fingers = FingerGestures()
    tap(&fingers, input, landing: .zero, lifting: .milliseconds(80))
    tap(&fingers, input, landing: .milliseconds(160), lifting: .milliseconds(240))
    let lands = Duration.milliseconds(320)
    _ = fingers.landed(at: lands)
    input.fingerLanded(at: lands)
    let time = lands + .milliseconds(100)
    fingers.travelled(by: CGPoint(x: 40, y: 0), at: time)
    carry(fingers.pointerPanned(by: CGPoint(x: 40, y: 0), at: time), input, at: time)
    carry(fingers.pointerPanEnded(by: .zero, cancelled: false, at: time), input, at: time)
    let clicks = sent.all.compactMap { if case .click(let click) = $0 { click } else { nil } }
    #expect(clicks.map(\.down) == [true, false, true, false])
    #expect(clicks.map(\.count) == [1, 1, 2, 2])
    let moves = sent.all.compactMap { if case .pointer(let pointer) = $0 { pointer } else { nil } }
    #expect(moves.allSatisfy { $0.buttons.isEmpty })
  }

  // One finger's tap at the drawn pointer, as the stage tells it: landed, lifted, then the tap's click.
  private func tap(_ fingers: inout FingerGestures, _ input: StageInput, landing: Duration, lifting: Duration) {
    _ = fingers.landed(at: landing)
    input.fingerLanded(at: landing)
    fingers.lifted(at: lifting)
    if fingers.taps(1) {
      input.tap(Click.primary, at: landed, in: picture, time: lifting)
    }
  }

  // The pointer's steps carried out as the stage's stroke on the pad carries them.
  private func carry(_ steps: [FingerGestures.Step], _ input: StageInput, at time: Duration) {
    for step in steps {
      switch step {
      case .pointerBegan(let travel), .pointerMoved(let travel):
        input.pointerMoved(finger(travel, at: time), in: picture)
      default:
        break
      }
    }
  }

  private func finger(_ travel: CGPoint, at time: Duration) -> FingerMove {
    FingerMove(travel: travel, speed: 50, time: time, display: picture, room: picture.width)
  }
}
