import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StageInputHapticsTests {
  private let picture = CGSize(width: 1000, height: 500)
  private let landed = CGPoint(x: 100, y: 100)
  private let heard = HapticsHeard()
  private let clock = ManualClock()

  // Input controlling Studio, whose haptics play to the test while they are allowed.
  private func controlling(allowed: Bool = true) -> StageInput {
    let (input, _) = StageInput.controlling(clock: clock, haptics: heard.player) { allowed }
    return input
  }

  // A row event as the stage takes it: the row first, then what is felt of it.
  private func row(_ event: KeyRowEvent, on input: StageInput) {
    input.row(event, at: input.elapsed())
    input.feel(event)
  }

  @Test("a finger landing on a key plays one light tap for its touch, a scrolling middle's later press none")
  func keyOncePerTouch() {
    let input = controlling()
    row(.landed(.escape), on: input)
    clock.advance(by: .milliseconds(300))
    row(.press(.escape), on: input)
    row(.lift(.escape), on: input)
    #expect(heard.played == [.light])
    clock.advance(by: .seconds(1))
    row(.press(.escape), on: input)
    row(.lift(.escape), on: input)
    #expect(heard.played == [.light, .light])
  }

  @Test("VoiceOver pressing a key plays nothing")
  func activateIsQuiet() {
    let input = controlling()
    row(.activate(.tab), on: input)
    #expect(heard.played.isEmpty)
  }

  @Test("a modifier tapped twice plays a light tap each time and a firmer one once as it locks")
  func lock() {
    let input = controlling()
    row(.press(.shift), on: input)
    row(.lift(.shift), on: input)
    clock.advance(by: .milliseconds(200))
    row(.press(.shift), on: input)
    row(.lift(.shift), on: input)
    #expect(input.row.latches[.shift] == .locked)
    #expect(heard.played == [.light, .light, .medium])
    clock.advance(by: .seconds(1))
    row(.press(.shift), on: input)
    row(.lift(.shift), on: input)
    #expect(heard.played == [.light, .light, .medium, .light])
  }

  @Test("the joystick's landing plays nothing, its first arrow ticks, and the rim plays once however the finger rests")
  func joystick() {
    let input = controlling()
    row(.press(.arrows), on: input)
    #expect(heard.played.isEmpty)
    #expect(heard.prepared.contains(.rigid))
    row(.slide(CGSize(width: 8, height: 0)), on: input)
    #expect(heard.played == [.selection])
    let reach = KeyRowLayout.knobReach
    for width in [reach, reach - 1, reach + 1, reach - 1, reach + 2] {
      clock.advance(by: .milliseconds(150))
      row(.slide(CGSize(width: width, height: 0)), on: input)
    }
    #expect(heard.played == [.selection, .rigid])
    row(.slide(CGSize(width: 0, height: reach + 4)), on: input)
    #expect(heard.played == [.selection, .rigid, .selection, .rigid])
    row(.lift(.arrows), on: input)
    clock.advance(by: .seconds(1))
    row(.press(.arrows), on: input)
    row(.slide(CGSize(width: reach + 1, height: 0)), on: input)
    #expect(heard.played == [.selection, .rigid, .selection, .rigid, .selection, .rigid])
  }

  @Test("a tap to click at Trackpad mode's pointer plays a light tap, a tap in Touch mode nothing")
  func clicks() {
    let input = controlling()
    input.touchMode = .touch
    input.tap(Click.primary, at: landed, in: picture, time: .zero)
    #expect(heard.played.isEmpty)
    input.touchMode = .trackpad
    input.tap(Click.primary, at: landed, in: picture, time: .seconds(1))
    #expect(heard.played == [.light])
    #expect(heard.strengths == [TouchLayout.tapFeel])
    clock.advance(by: .seconds(1))
    input.tap(Click.secondary, at: landed, in: picture, time: .seconds(2), fingers: false)
    #expect(heard.played == [.light])
  }

  @Test("a right-click at Trackpad mode's pointer plays a firmer tap than a click, at full strength, each time")
  func rightClicks() {
    let input = controlling()
    input.touchMode = .trackpad
    input.tap(Click.secondary, at: landed, in: picture, time: .zero)
    clock.advance(by: .seconds(1))
    input.tap(Click.secondary, at: landed, in: picture, time: .seconds(1))
    #expect(heard.played == [.medium, .medium])
    #expect(heard.strengths == [1, 1])
  }

  @Test("one finger's hold grabs and drops once each in its stroke, two fingers' hold plays nothing")
  func grabAndDrop() {
    let input = controlling()
    input.holdPressed(Click.secondary, at: landed, in: picture, time: .zero)
    input.holdLifted(Click.secondary, in: picture)
    #expect(heard.played.isEmpty)
    input.holdPressed(Click.primary, at: landed, in: picture, time: .seconds(1))
    input.holdLifted(Click.primary, in: picture)
    clock.advance(by: .seconds(1))
    input.holdPressed(Click.primary, at: landed, in: picture, time: .seconds(2))
    #expect(heard.played == [.rigid, .soft])
    input.haptics.ended(.stage)
    input.holdLifted(Click.primary, in: picture)
    #expect(heard.played == [.rigid, .soft, .soft])
  }

  @Test("a finger placing Trackpad mode's pointer is felt as it lands, not as it moves on in the stroke")
  func placedOnce() {
    let input = controlling()
    input.touchMode = .trackpad
    for step in 0..<5 {
      clock.advance(by: .milliseconds(200))
      input.pointerPlaced(at: CGPoint(x: 100 + step * 10, y: 100), in: picture)
    }
    #expect(heard.played == [.soft])
  }

  @Test("an edge reached and a system swipe that goes each play once in their stroke")
  func edgeAndSwipe() {
    let input = controlling()
    input.reachEdge(CGPoint(x: 0, y: 250), in: picture)
    input.reachEdge(CGPoint(x: 0, y: 260), in: picture)
    #expect(heard.played == [.light])
    input.haptics.ended(.stage)
    clock.advance(by: .seconds(1))
    input.swipeBegan(.three)
    for travel in stride(from: CGFloat(20), through: 200, by: 20) {
      input.swipeMoved(by: CGPoint(x: travel, y: 0))
    }
    input.swipeEnded()
    #expect(heard.played == [.light, .light])
  }

  @Test("nothing plays while the person keeps haptics off")
  func off() {
    let input = controlling(allowed: false)
    row(.press(.escape), on: input)
    input.touchMode = .trackpad
    input.tap(Click.primary, at: landed, in: picture, time: .zero)
    input.holdPressed(Click.primary, at: landed, in: picture, time: .seconds(1))
    #expect(heard.played.isEmpty)
  }
}
