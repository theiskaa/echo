import Testing

@testable import EchoHost

struct QualityRuleTests {
  private let screen = 3456 * 2234

  @Test("a typed letter goes at the finest quality, whatever the link")
  func typing() {
    let rule = QualityRule()
    #expect(rule.qp(changed: 40 * 40, bytesPerSecond: LinkEstimate.rates.lowerBound) == QualityRule.finest)
  }

  @Test("a typed letter over a screen last sent coarser goes at the finest whose cost with that screen fits a step")
  func overCoarse() {
    let rule = QualityRule()
    let letter = 40 * 40
    let rate = 200_000
    let qp = rule.qp(changed: letter, over: (32, screen), bytesPerSecond: rate).qp
    let step = Double(rate) * Double(Sharpening.stepBudget) / 1_000_000_000
    #expect(qp > QualityRule.finest)
    #expect(qp <= 32)
    #expect(qp == 32 || rule.predicted(changed: letter, qp: qp, over: (32, screen)) <= step)
    #expect(qp == QualityRule.finest || rule.predicted(changed: letter, qp: qp - 1, over: (32, screen)) > step)
  }

  @Test("a typed letter goes at the finest over a screen already that fine, or on a link fast enough to make it so")
  func overFine() {
    let rule = QualityRule()
    let letter = 40 * 40
    #expect(
      rule.qp(changed: letter, over: (QualityRule.finest, screen), bytesPerSecond: 200_000).qp == QualityRule.finest
    )
    #expect(rule.qp(changed: letter, over: (22, screen), bytesPerSecond: 60_000_000).qp == QualityRule.finest)
    #expect(rule.qp(changed: letter, over: nil, bytesPerSecond: 200_000).qp == QualityRule.finest)
  }

  @Test("a change too large to go at the finest anyway is chosen as before, whatever lies coarse")
  func largeOverCoarse() {
    let rule = QualityRule()
    let rate = 2_000_000
    let choice = rule.qp(changed: screen, over: (44, screen), bytesPerSecond: rate)
    #expect(choice.qp == rule.qp(changed: screen, bytesPerSecond: rate))
    #expect(choice.refines == nil)
  }

  @Test("a whole new screen goes at the finest quality that arrives within a 60 Hz slot")
  func newScreen() {
    let rule = QualityRule()
    let rate = 12_000_000
    let qp = rule.qp(changed: screen, bytesPerSecond: rate)
    #expect(rule.predicted(changed: screen, qp: qp) <= Double(rate) / QualityRule.slotsPerSecond)
    #expect(rule.predicted(changed: screen, qp: qp - 1) > Double(rate) / QualityRule.slotsPerSecond)
  }

  @Test("a faster link buys a finer picture for the same change")
  func faster() {
    let rule = QualityRule()
    let fast = rule.qp(changed: screen, bytesPerSecond: 8_000_000)
    let slow = rule.qp(changed: screen, bytesPerSecond: 800_000)
    #expect(fast < slow)
  }

  @Test("one cheap frame moves the cost a tenth of the way, and tiny frames don't move it at all")
  func steady() {
    var rule = QualityRule()
    let before = rule.predicted(changed: screen, qp: 30)
    rule.learn(bytes: 300, changed: 40, qp: 44)
    #expect(rule.predicted(changed: screen, qp: 30) == before)
    rule.learn(bytes: 300, changed: 20_000, qp: 44)
    #expect(rule.predicted(changed: screen, qp: 30) > before * 0.6)
  }

  @Test("a frame that cost twice the prediction or more moves the cost most of the way at once")
  func catchesUp() {
    var rule = QualityRule()
    let before = rule.predicted(changed: screen, qp: 30)
    rule.learn(bytes: 5_000_000, changed: 20_000, qp: 44)
    #expect(rule.predicted(changed: screen, qp: 30) > before * 1.5)
  }

  @Test("a run of cheap frames brings the prediction down towards what they cost")
  func learnsRun() {
    var rule = QualityRule()
    let before = rule.predicted(changed: screen, qp: 30)
    for _ in 0..<50 {
      rule.learn(bytes: 20_300, changed: 2_000_000, qp: 30)
    }
    let after = rule.predicted(changed: screen, qp: 30)
    #expect(after < before / 2)
    #expect(after > QualityRule.floor + Double(screen) * 0.009)
  }

  @Test("a key frame goes as a whole new picture does, past QP 44 only when even that wouldn't fit a slot")
  func keyFrame() {
    let rule = QualityRule()
    let pixels = 3456 * 2234
    let fast = 50_000_000
    let slow = 4_620_000
    let slot = Double(slow) / QualityRule.slotsPerSecond
    let qp = rule.keyQP(pixels: pixels, bytesPerSecond: slow)
    #expect(rule.keyQP(pixels: pixels, bytesPerSecond: fast) == rule.qp(changed: pixels, bytesPerSecond: fast))
    #expect(qp > QualityRule.coarsest)
    #expect(rule.predicted(changed: pixels, qp: qp) <= slot)
    #expect(rule.predicted(changed: pixels, qp: qp - 1) > slot)
  }
}
