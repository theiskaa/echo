import Testing

@testable import EchoViewer

struct LivenessTests {
  // A session let in at 10 s that last heard a reply at 12 s.
  private static func answered() -> Liveness {
    var liveness = Liveness()
    liveness.admitted(at: .seconds(10))
    _ = liveness.replied(at: .seconds(12), arrived: 0)
    return liveness
  }

  @Test("a session lasted as long as its link answered once in, and nothing before it was let in")
  func inFor() {
    var liveness = Liveness()
    #expect(liveness.inFor == nil)
    liveness.admitted(at: .seconds(10))
    #expect(liveness.inFor == .zero)
    _ = liveness.replied(at: .seconds(12), arrived: 0)
    _ = liveness.check(at: .seconds(20))
    #expect(liveness.inFor == .seconds(2))
  }

  @Test("silence counts from the last reply: a standby is wanted, the picture pauses, then the link is given up")
  func silence() {
    var liveness = Self.answered()
    #expect(liveness.check(at: .milliseconds(12_100)) == Liveness.Check(step: .wait, silent: false, line: nil))
    let noticed = liveness.check(at: .milliseconds(12_750))
    #expect(noticed?.step == .dialStandby && noticed?.silent == false && noticed?.line != nil)
    let paused = liveness.check(at: .milliseconds(13_250))
    #expect(paused == Liveness.Check(step: .wait, silent: true, line: nil))
    #expect(!liveness.givenUp)
    #expect(liveness.check(at: .milliseconds(17_250))?.step == .giveUp)
    #expect(liveness.givenUp)
  }

  @Test("a reply ends the silence, with its line for the log once it had been noticed")
  func replyEndsSilence() {
    var liveness = Self.answered()
    #expect(liveness.replied(at: .milliseconds(12_050), arrived: 3) == nil)
    _ = liveness.check(at: .milliseconds(13_500))
    let line = liveness.replied(at: .milliseconds(13_600), arrived: 5)
    #expect(line?.contains("2 frames arrived meanwhile") == true)
    #expect(liveness.check(at: .milliseconds(13_700)) == Liveness.Check(step: .wait, silent: false, line: nil))
  }

  @Test("a standby that connects while the link is silent takes over, and the link is never given up after")
  func standbyTakesOver() {
    var liveness = Self.answered()
    _ = liveness.check(at: .seconds(13))
    let taken = liveness.standbyConnected(at: .milliseconds(13_400), ending: false, arrived: 0)
    guard case .takesOver(.milliseconds(1_400), let line) = taken else {
      Issue.record("the standby didn't take over: \(taken)")
      return
    }
    #expect(line?.contains("a standby took over") == true)
    #expect(liveness.handedOver)
    #expect(liveness.check(at: .seconds(30)) == nil)
    #expect(!liveness.givenUp)
    #expect(liveness.ended(at: .seconds(30), arrived: 0, .ended) == nil)
  }

  @Test("a standby is let go when the link answered again, was given up, or the session is ending")
  func standbyLetGo() {
    var answered = Self.answered()
    _ = answered.check(at: .seconds(13))
    _ = answered.replied(at: .milliseconds(13_100), arrived: 0)
    #expect(answered.standbyConnected(at: .milliseconds(13_200), ending: false, arrived: 0) == .letGo(answered: true))
    var givenUp = Self.answered()
    _ = givenUp.check(at: .seconds(18))
    #expect(givenUp.standbyConnected(at: .seconds(18), ending: false, arrived: 0) == .letGo(answered: false))
    var ending = Self.answered()
    _ = ending.check(at: .seconds(13))
    #expect(ending.standbyConnected(at: .seconds(14), ending: true, arrived: 0) == .letGo(answered: false))
    #expect(!answered.handedOver && !givenUp.handedOver && !ending.handedOver)
  }

  @Test(
    "a standby that connects while a paste's bytes are on their way is let go, as handing over would cut it for good"
  )
  func standbyLetGoWhileSending() {
    var liveness = Self.answered()
    _ = liveness.check(at: .seconds(13))
    let connected = liveness.standbyConnected(at: .milliseconds(13_400), ending: false, arrived: 0, sending: true)
    #expect(connected == .letGo(answered: false))
    #expect(!liveness.handedOver)
  }

  @Test("after a standby that failed, the next is wanted once a second has passed since it was dialled")
  func nextStandby() {
    var liveness = Self.answered()
    #expect(liveness.check(at: .seconds(13))?.step == .dialStandby)
    #expect(liveness.check(at: .milliseconds(14_500))?.step == .wait)
    liveness.standbyFailed()
    #expect(liveness.check(at: .milliseconds(14_600))?.step == .dialStandby)
    liveness.standbyFailed()
    #expect(liveness.check(at: .milliseconds(14_850))?.step == .wait)
  }
}
