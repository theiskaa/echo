import CoreGraphics
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

/// One finger's strokes on Trackpad mode's pad, from the finger's own samples down to what goes to the Mac, carried
/// out by the input as the stage tells it.
@MainActor
struct TrackpadClickTests {
  private let picture = CGSize(width: 1000, height: 500)
  private let origin = CGPoint(x: 100, y: 100)

  @Test("a tap then a finger moving soon after clicks once and only moves the pointer, never dragging what it clicked")
  func tapThenMoveOnlyMoves() throws {
    let (input, sent) = StageInput.controlling(trackpad: true)
    tap(input, landing: .zero, lifting: .milliseconds(80))
    let lands = Duration.milliseconds(200)
    slide(input, landing: lands, steps: 6, by: CGPoint(x: 12, y: 0), every: .milliseconds(16))
    let clicks = sent.all.compactMap { if case .click(let click) = $0 { click } else { nil } }
    #expect(clicks.map(\.down) == [true, false])
    #expect(clicks.map(\.count) == [1, 1])
    let moves = sent.all.compactMap { if case .pointer(let pointer) = $0 { pointer } else { nil } }
    #expect(moves.count > 1)
    #expect(moves.allSatisfy { $0.buttons.isEmpty })
  }

  @Test("two taps then a finger moving still leave no button down, the second tap a double click")
  func doubleTapThenMoveOnlyMoves() throws {
    let (input, sent) = StageInput.controlling(trackpad: true)
    tap(input, landing: .zero, lifting: .milliseconds(80))
    tap(input, landing: .milliseconds(160), lifting: .milliseconds(240))
    slide(input, landing: .milliseconds(320), steps: 1, by: CGPoint(x: 40, y: 0), every: .milliseconds(100))
    let clicks = sent.all.compactMap { if case .click(let click) = $0 { click } else { nil } }
    #expect(clicks.map(\.down) == [true, false, true, false])
    #expect(clicks.map(\.count) == [1, 1, 2, 2])
    let moves = sent.all.compactMap { if case .pointer(let pointer) = $0 { pointer } else { nil } }
    #expect(moves.allSatisfy { $0.buttons.isEmpty })
  }

  @Test("a finger landing just after Take Control on the pad may slide, but its tap clicks nothing, as a second tap")
  func landsAsControlIsTaken() {
    let clock = ManualClock()
    let (input, sent) = StageInput.kept(clock: clock)
    input.touchMode = .trackpad
    input.show(.watching)
    input.takenOnPad()
    input.show(.controlling)
    slide(input, landing: .zero, steps: 3, by: CGPoint(x: 8, y: 0), every: .milliseconds(16))
    #expect(sent.all.contains { if case .pointer = $0 { true } else { false } })
    clock.advance(by: KeyRowLayout.settle - .milliseconds(1))
    land(input, at: .milliseconds(200))
    clock.advance(by: .milliseconds(80))
    _ = input.padLifted(sample(.zero, at: .milliseconds(280)), cancelled: false, in: travel)
    #expect(!sent.all.contains { if case .click = $0 { true } else { false } })
    tap(input, landing: .milliseconds(400), lifting: .milliseconds(480))
    #expect(sent.all.contains { if case .click = $0 { true } else { false } })
  }

  @Test("a tap as soon as control comes back clicks, as nobody pressed Take Control on the pad")
  func tapsAsControlComesBack() {
    let (input, sent) = StageInput.kept()
    input.touchMode = .trackpad
    input.show(.watching)
    input.show(.controlling)
    tap(input, landing: .zero, lifting: .milliseconds(80))
    #expect(sent.all.contains { if case .click = $0 { true } else { false } })
  }

  @Test("a tap on a word being said has it fixed and clicks nothing, one beside it clicks, and a slide over it moves")
  func tapsWord() {
    for (onWord, clicks) in [(true, 0), (false, 2)] {
      let (input, sent) = StageInput.controlling(trackpad: true)
      let asked = Told<CGPoint>()
      input.talk = TalkUnderWay(
        end: { _ in },
        fixWord: {
          asked.record($0)
          return onWord
        }
      )
      slide(input, landing: .zero, steps: 3, by: CGPoint(x: 8, y: 0), every: .milliseconds(16))
      #expect(asked.all.isEmpty)
      #expect(sent.all.contains { if case .pointer = $0 { true } else { false } })
      tap(input, landing: .milliseconds(200), lifting: .milliseconds(280))
      #expect(asked.all == [origin])
      #expect(sent.all.filter { if case .click = $0 { true } else { false } }.count == clicks)
    }
  }

  @Test("a six-point nudge at 500 points a second moves the pointer and never taps")
  func nudgeMoves() {
    let (input, sent) = StageInput.controlling(trackpad: true)
    slide(input, landing: .zero, steps: 3, by: CGPoint(x: 2, y: 0), every: .milliseconds(4))
    let clicks = sent.all.filter { if case .click = $0 { true } else { false } }
    let moves = sent.all.filter { if case .pointer = $0 { true } else { false } }
    #expect(clicks.isEmpty)
    #expect(moves.count == 1)
  }

  @Test("a second finger landing before the stroke is decided takes the preview back, and nothing goes")
  func lateSecondFingerWithdraws() {
    let (input, sent) = StageInput.controlling(trackpad: true)
    let before = input.pointerPoint(in: picture)
    land(input, at: .zero)
    let shown = input.padMoved([sample(CGPoint(x: 3, y: 0), at: .milliseconds(8))], in: travel)
    let joined = input.padJoined(in: travel, at: .milliseconds(30))
    #expect(shown.count == 1)
    #expect(joined == [.pointer(before)])
    #expect(input.pointerPoint(in: picture) == before)
    #expect(sent.all.isEmpty)
  }

  @Test("a second tap after a move to another target is a fresh single click, however near and soon")
  func reaimClicksOnce() {
    let (input, sent) = StageInput.controlling(trackpad: true)
    tap(input, landing: .zero, lifting: .milliseconds(60))
    slide(input, landing: .milliseconds(100), steps: 2, by: CGPoint(x: 4, y: 0), every: .milliseconds(30))
    tap(input, landing: .milliseconds(220), lifting: .milliseconds(280))
    let counts = sent.all.compactMap { if case .click(let click) = $0 { click.count } else { nil } }
    #expect(counts == [1, 1, 1, 1])
  }

  @Test("a held button and a free pointer travel the same for the same samples, slow or fast", arguments: [4, 12])
  func heldTravelsAsFree(stride: CGFloat) {
    let step = CGPoint(x: stride, y: 0)
    let (free, _) = StageInput.controlling(trackpad: true)
    let freeFrom = free.pointerPoint(in: picture)
    slide(free, landing: .zero, steps: 8, by: step, every: .milliseconds(8))
    let freeTravel = free.pointerPoint(in: picture).x - freeFrom.x
    let (held, sent) = StageInput.controlling(trackpad: true)
    land(held, at: .zero)
    let pressed = OneFinger.holdTime
    _ = held.padWoke(at: pressed, in: travel)
    let heldFrom = held.pointerPoint(in: picture)
    var at = CGPoint.zero
    for index in 1...8 {
      at.x += step.x
      _ = held.padMoved([sample(at, at: pressed + .milliseconds(8 * index))], in: travel)
    }
    let heldTravel = held.pointerPoint(in: picture).x - heldFrom.x
    let downs = sent.all.filter { if case .click(let click) = $0 { click.down } else { false } }
    #expect(downs.count == 1)
    #expect(abs(heldTravel - freeTravel) <= freeTravel * 0.02)
  }

  @Test("the same stroke sampled at 60 and at 120 Hz travels the same, within 2 percent")
  func sampleRateTravelsTheSame() {
    func travelled(every gap: Duration, steps: Int) -> CGFloat {
      let (input, _) = StageInput.controlling(trackpad: true)
      let from = input.pointerPoint(in: picture)
      let seconds = CGFloat(gap / .seconds(1))
      slide(input, landing: .zero, steps: steps, by: CGPoint(x: 500 * seconds, y: 0), every: gap)
      return input.pointerPoint(in: picture).x - from.x
    }
    let fast = travelled(every: .microseconds(8_333), steps: 24)
    let slow = travelled(every: .microseconds(16_667), steps: 12)
    #expect(abs(fast - slow) <= slow * 0.02)
  }

  private var travel: PadTravel {
    PadTravel(picture: picture, display: picture, width: picture.width)
  }

  private func sample(_ moved: CGPoint, at time: Duration) -> FingerSample {
    FingerSample(point: CGPoint(x: origin.x + moved.x, y: origin.y + moved.y), time: time)
  }

  // One finger lands on the pad, as the stage tells it.
  private func land(_ input: StageInput, at time: Duration) {
    input.fingerLanded(at: time)
    input.padLanded(sample(.zero, at: time), stroke: .pointer(Click.primary), inWindow: origin, in: picture)
  }

  // One finger's still tap on the pad.
  private func tap(_ input: StageInput, landing: Duration, lifting: Duration) {
    land(input, at: landing)
    _ = input.padLifted(sample(.zero, at: lifting), cancelled: false, in: travel)
  }

  // One finger slides by a step each gap, then lifts where it last was.
  private func slide(_ input: StageInput, landing: Duration, steps: Int, by step: CGPoint, every gap: Duration) {
    land(input, at: landing)
    var at = CGPoint.zero
    var time = landing
    for _ in 0..<steps {
      at = CGPoint(x: at.x + step.x, y: at.y + step.y)
      time += gap
      _ = input.padMoved([sample(at, at: time)], in: travel)
    }
    _ = input.padLifted(sample(at, at: time), cancelled: false, in: travel)
  }
}
