import Testing

@testable import EchoHost

struct SharpeningTests {
  private let screen = 3456 * 2234
  private let second: UInt64 = 1_000_000_000

  @Test("a new picture finer than the coarse parts leaves them that fine, and at the finest, nothing left to sharpen")
  func refined() {
    var sharpening = Sharpening()
    sharpening.sent(qp: 32, area: screen, of: screen, at: 0)
    sharpening.refined(to: 40)
    #expect(sharpening.coarse?.qp == 32)
    sharpening.refined(to: 26)
    #expect(sharpening.coarse?.qp == 26)
    #expect(sharpening.coarse?.area == screen)
    sharpening.refined(to: QualityRule.finest)
    #expect(sharpening.coarse == nil)
  }

  @Test("a caret blinking at the coarse parts' quantizer leaves the second's wait for the finest running")
  func caretKeepsWait() {
    var sharpening = Sharpening()
    sharpening.sent(qp: 30, area: screen / 2, of: screen, at: 0)
    sharpening.sent(qp: 30, area: 40 * 40, of: screen, at: second / 2, small: true)
    #expect(sharpening.coarseAt == 0)
    sharpening.sent(qp: 34, area: 40 * 40, of: screen, at: second, small: true)
    #expect(sharpening.coarseAt == second)
    #expect(sharpening.coarse?.qp == 34)
  }

  @Test("a coarse still picture is sharpened to QP 22, each step the finest within 150 ms of the link")
  func toSharp() {
    var quality = QualityRule()
    for _ in 0..<50 {
      quality.learn(bytes: 50_300, changed: screen, qp: 30)
    }
    var sharpening = Sharpening()
    sharpening.sent(qp: 40, area: screen, of: screen, at: 0)
    let budget = 2_000_000.0 * 0.15
    var steps: [UInt8] = []
    while let qp = sharpening.next(still: second / 2, now: second / 2, quality: quality, bytesPerSecond: 2_000_000) {
      let size = quality.predicted(changed: screen, qp: qp)
      #expect(size <= budget)
      steps.append(qp)
      sharpening.stepped(to: qp, at: second / 2, bytesPerSecond: 800_000)
    }
    #expect(steps.last == Sharpening.sharp)
    #expect(steps == steps.sorted(by: >))
  }

  @Test("after a second still it goes to the finest on a fast link; on a slow one, to sharp in one step, no further")
  func toFinest() {
    var quality = QualityRule()
    for _ in 0..<50 {
      quality.learn(bytes: 50_300, changed: screen, qp: 30)
    }
    var fast = Sharpening()
    fast.sent(qp: 40, area: screen, of: screen, at: 0)
    fast.stepped(to: Sharpening.sharp, at: second / 2, bytesPerSecond: 3_000_000)
    #expect(fast.next(still: second, now: second, quality: quality, bytesPerSecond: 20_000_000) == QualityRule.finest)
    var slow = Sharpening()
    slow.sent(qp: 40, area: screen, of: screen, at: 0)
    slow.stepped(to: Sharpening.sharp, at: second / 2, bytesPerSecond: 200_000)
    #expect(slow.next(still: second, now: second, quality: quality, bytesPerSecond: 300_000) == nil)
    var coarse = Sharpening()
    coarse.sent(qp: 40, area: screen, of: screen, at: 0)
    #expect(coarse.next(still: second, now: second, quality: quality, bytesPerSecond: 100_000) == Sharpening.sharp)
  }

  @Test("a step short of sharp chosen just before a second still never settles the picture, though it ends after")
  func chosenBeforeTheSecond() {
    var quality = QualityRule()
    for _ in 0..<50 {
      quality.learn(bytes: 50_300, changed: screen, qp: 30)
    }
    var sharpening = Sharpening()
    sharpening.sent(qp: 40, area: screen, of: screen, at: 0)
    sharpening.stepped(to: Sharpening.sharp + 4, at: second - 1_000_000, bytesPerSecond: 800_000)
    let next = sharpening.next(still: second, now: second + 10_000_000, quality: quality, bytesPerSecond: 300_000)
    #expect(next == Sharpening.sharp)
  }

  @Test("a second after the picture went coarse it goes on to the finest, though a caret blinked since")
  func caretBlinking() {
    var quality = QualityRule()
    for _ in 0..<50 {
      quality.learn(bytes: 50_300, changed: screen, qp: 30)
    }
    var sharpening = Sharpening()
    sharpening.sent(qp: 40, area: screen, of: screen, at: 0)
    sharpening.stepped(to: Sharpening.sharp, at: second / 2, bytesPerSecond: 800_000)
    // Still only 400 ms since the caret's last blink, but a second since the picture went coarse.
    let next = sharpening.next(still: 400_000_000, now: second, quality: quality, bytesPerSecond: 20_000_000)
    #expect(next == QualityRule.finest)
  }

  @Test("nothing goes again before the picture has been still for 300 ms, or when it was sent sharp")
  func notYet() {
    var sharpening = Sharpening()
    #expect(sharpening.next(still: second, now: second, quality: QualityRule(), bytesPerSecond: 4_000_000) == nil)
    sharpening.sent(qp: 22, area: screen, of: screen, at: 0)
    #expect(
      sharpening.next(still: second / 2, now: second / 2, quality: QualityRule(), bytesPerSecond: 4_000_000) == nil
    )
    sharpening.sent(qp: 40, area: screen, of: screen, at: 0)
    #expect(
      sharpening.next(
        still: Sharpening.stillFor - 1,
        now: Sharpening.stillFor - 1,
        quality: QualityRule(),
        bytesPerSecond: 4_000_000
      ) == nil
    )
  }

  @Test("a sharp change, like a blinking caret, leaves the coarse rest of the picture to be sharpened")
  func caret() {
    var sharpening = Sharpening()
    sharpening.sent(qp: 40, area: screen, of: screen, at: 0)
    sharpening.sent(qp: 18, area: 20 * 40, of: screen, at: 0)
    #expect(sharpening.coarse?.qp == 40)
    #expect(sharpening.coarse?.area == screen)
  }

  @Test("a still picture sent anywhere from QP 23 to 51 ends sharp, at 200 KB/s, 800 KB/s and 3 MB/s alike")
  func everyStartEndsSharp() {
    let picture = 1920 * 1080
    let quality = QualityRule()
    for rate in [200_000, 800_000, 3_000_000] {
      for start: UInt8 in 23...51 {
        var sharpening = Sharpening()
        sharpening.sent(qp: start, area: picture, of: picture, at: 0)
        var last = start
        for now in stride(from: second * 3 / 10, to: 5 * second, by: Int(second / 20)) {
          if let qp = sharpening.next(still: now, now: now, quality: quality, bytesPerSecond: rate) {
            sharpening.stepped(to: qp, at: now, bytesPerSecond: rate)
            last = qp
          }
        }
        #expect(last <= Sharpening.sharp, "from QP \(start) at \(rate) B/s")
      }
    }
  }

  @Test("a picture at QP 23 to 25 goes sharp once still, though that step is under four finer")
  func nearlySharp() {
    let picture = 1920 * 1080
    let quality = QualityRule()
    for start: UInt8 in 23...25 {
      var sharpening = Sharpening()
      sharpening.sent(qp: start, area: picture, of: picture, at: 0)
      let next = sharpening.next(still: second / 2, now: second / 2, quality: quality, bytesPerSecond: 3_000_000)
      #expect(next == Sharpening.sharp)
    }
  }

  @Test("a step that fit only down to QP 24 is followed, a second on, by the one to sharp")
  func stepLandsShort() {
    let picture = 1920 * 1080
    let quality = QualityRule()
    var sharpening = Sharpening()
    sharpening.sent(qp: 44, area: picture, of: picture, at: 0)
    let first = sharpening.next(still: second / 2, now: second / 2, quality: quality, bytesPerSecond: 800_000)
    #expect(first == 24)
    sharpening.stepped(to: 24, at: second / 2, bytesPerSecond: 800_000)
    let early = second * 3 / 5
    #expect(sharpening.next(still: early, now: early, quality: quality, bytesPerSecond: 800_000) == nil)
    #expect(sharpening.next(still: second, now: second, quality: quality, bytesPerSecond: 800_000) == Sharpening.sharp)
  }

  @Test(
    "a new part's first picture, as after a zoom, goes sharp in one step at once, unless something was typed over it"
  )
  func newInOneStep() {
    let picture = 1920 * 1080
    let quality = QualityRule()
    var zoomed = Sharpening()
    zoomed.sent(qp: 44, area: picture, of: picture, at: 0, first: true)
    let soon = second / 10
    #expect(zoomed.next(still: second, now: soon, quality: quality, bytesPerSecond: 800_000) == Sharpening.sharp)
    var typed = zoomed
    typed.sent(qp: 40, area: 40 * 40, of: picture, at: soon / 2, small: true)
    #expect(typed.next(still: second, now: soon, quality: quality, bytesPerSecond: 800_000) == 24)
  }

  @Test("a new part's one step that the link left short of sharp is its last, as one a second on is")
  func newStepOnce() {
    let quality = QualityRule()
    var zoomed = Sharpening()
    zoomed.sent(qp: 51, area: screen, of: screen, at: 0, first: true)
    let rate = 200_000
    let soon = Sharpening.stillFor
    let step = zoomed.next(still: soon, now: soon, quality: quality, bytesPerSecond: rate)
    #expect(step.map { $0 > Sharpening.sharp } == true)
    zoomed.stepped(to: step ?? Sharpening.sharp, at: soon, bytesPerSecond: rate)
    var cheaper = quality
    for _ in 0..<50 {
      cheaper.learn(bytes: 50_000, changed: screen, qp: 30)
    }
    #expect(zoomed.next(still: 2 * second, now: 2 * second, quality: cheaper, bytesPerSecond: rate) == nil)
  }

  @Test("a step to sharp that would take over a second of the link goes only to the finest that fits one, once")
  func restBounded() {
    let quality = QualityRule()
    var sharpening = Sharpening()
    sharpening.sent(qp: 44, area: screen, of: screen, at: 0)
    let rate = 200_000
    let step = sharpening.next(still: second, now: second, quality: quality, bytesPerSecond: rate)
    let budget = Double(rate) * Double(Sharpening.restBudget) / Double(second)
    #expect(quality.predicted(changed: screen, qp: Sharpening.sharp) > budget)
    #expect(step.map { quality.predicted(changed: screen, qp: $0) <= budget } == true)
    #expect(step.map { quality.predicted(changed: screen, qp: $0 - 1) > budget } == true)
    sharpening.stepped(to: step ?? Sharpening.sharp, at: second, bytesPerSecond: rate)
    #expect(sharpening.next(still: 2 * second, now: 2 * second, quality: quality, bytesPerSecond: rate) == nil)
    // What a step costs is learned lower meanwhile: still no second step.
    var cheaper = quality
    for _ in 0..<50 {
      cheaper.learn(bytes: 50_000, changed: screen, qp: 30)
    }
    #expect(sharpening.next(still: 3 * second, now: 3 * second, quality: cheaper, bytesPerSecond: rate) == nil)
    sharpening.sent(qp: 44, area: screen, of: screen, at: 4 * second)
    #expect(sharpening.next(still: 5 * second, now: 5 * second, quality: cheaper, bytesPerSecond: rate) != nil)
  }

  @Test("a picture left short of sharp by a slow link goes on once the link carries twice as much")
  func settledResumes() {
    let quality = QualityRule()
    var sharpening = Sharpening()
    sharpening.sent(qp: 44, area: screen, of: screen, at: 0)
    let rate = 200_000
    let step = sharpening.next(still: second, now: second, quality: quality, bytesPerSecond: rate)
    sharpening.stepped(to: step ?? Sharpening.sharp, at: second, bytesPerSecond: rate)
    #expect(step.map { $0 > Sharpening.sharp } == true)
    #expect(sharpening.next(still: 2 * second, now: 2 * second, quality: quality, bytesPerSecond: rate * 3 / 2) == nil)
    let finer = sharpening.next(still: 2 * second, now: 2 * second, quality: quality, bytesPerSecond: 2_000_000)
    #expect(finer.map { $0 < step ?? 0 } == true)
  }

  @Test("a second still, a step to sharp within a second of the link goes rather than a cheaper one short of it")
  func restInOneStep() {
    let picture = 1920 * 1080
    let quality = QualityRule()
    var sharpening = Sharpening()
    sharpening.sent(qp: 44, area: picture, of: picture, at: 0)
    #expect(sharpening.next(still: second, now: second, quality: quality, bytesPerSecond: 400_000) == Sharpening.sharp)
  }
}
