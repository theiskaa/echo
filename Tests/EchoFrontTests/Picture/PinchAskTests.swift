import CoreGraphics
import Testing

@testable import EchoFront

struct PinchAskTests {
  @Test("a slow pinch over a clearly coarse picture asks once for the zoom it reaches as the answer comes")
  func slowAsksAhead() throws {
    var rule = PinchAsk()
    let speed: CGFloat = 0.3
    var asked: [CGFloat] = []
    for step in 0...30 {
      let zoom = 0.6 * exp(speed * CGFloat(step) / 60)
      let now = Duration.milliseconds(step * 1_000 / 60)
      rule.moved(to: zoom, at: now)
      if let ahead = rule.due(at: now, magnified: 1.5, answer: AskTime.first) {
        asked.append(ahead / zoom)
      }
    }
    let gain = try #require(asked.first)
    #expect(asked.count == 1)
    #expect(abs(gain - exp(speed * 0.12)) < 0.002)
  }

  @Test("a fast pinch asks nothing, leaving where it rests to ask as the fingers lift")
  func fastStaysLocal() {
    var rule = PinchAsk()
    var asks = 0
    for step in 0...30 {
      let now = Duration.milliseconds(step * 1_000 / 60)
      rule.moved(to: 0.4 * exp(2 * CGFloat(step) / 60), at: now)
      if rule.due(at: now, magnified: 3, answer: AskTime.first) != nil {
        asks += 1
      }
    }
    #expect(asks == 0)
  }

  @Test("fingers held still a moment, however fast they moved, ask for where they hold")
  func pauseAsks() {
    var rule = PinchAsk()
    rule.moved(to: 0.5, at: .zero)
    rule.moved(to: 0.8, at: .milliseconds(16))
    let moving = rule.due(at: .milliseconds(16), magnified: 2, answer: AskTime.first)
    let held = rule.due(at: .milliseconds(16) + PinchAsk.pause, magnified: 2, answer: AskTime.first)
    #expect(moving == nil)
    #expect(held == 0.8)
  }

  @Test("a picture asked near the pixels the zoom shows asks nothing, however slow the pinch")
  func sharpEnoughWaits() {
    var rule = PinchAsk()
    rule.moved(to: 0.8, at: .zero)
    let held = rule.due(at: PinchAsk.pause, magnified: PinchAsk.soft - 0.01, answer: AskTime.first)
    #expect(held == nil)
  }

  @Test("the one ask a pinch makes is a slower answer's to make only while the pinch is slower still")
  func slowerAnswerNeedsSlowerPinch() {
    var quick = PinchAsk()
    var slow = PinchAsk()
    for step in 0...6 {
      let now = Duration.milliseconds(step * 1_000 / 60)
      quick.moved(to: 0.6 * exp(0.4 * CGFloat(step) / 60), at: now)
      slow.moved(to: 0.6 * exp(0.4 * CGFloat(step) / 60), at: now)
    }
    let last = Duration.milliseconds(100)
    #expect(quick.due(at: last, magnified: 2, answer: .milliseconds(120)) != nil)
    #expect(slow.due(at: last, magnified: 2, answer: .milliseconds(400)) == nil)
  }
}
