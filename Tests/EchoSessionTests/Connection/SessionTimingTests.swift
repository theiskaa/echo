import EchoLink
import EchoWire
import Testing

@testable import EchoHost
@testable import EchoViewer

/// The waits both Macs keep to one another: how long a viewer comes back, what the shared Mac holds for it meanwhile,
/// how long a Stop turns it away, and how often each probes at first.
struct SessionTimingTests {
  @Test("a viewer comes back within 125 s: two minutes of tries, after five seconds of silence gave its link up")
  func comesBackWithin() {
    #expect(ReconnectRule.lasting == .seconds(120))
    #expect(StallRule.givenUpAfter == .seconds(5))
    #expect(ComeBack.within == .seconds(125))
    #expect(ComeBack.within == ReconnectRule.lasting + StallRule.givenUpAfter)
  }

  @Test("what the shared Mac holds for a viewer, and an update's wait, last as long as the viewer may come back")
  func heldAsLongAsItComesBack() {
    #expect(HeldTransfers<String>.holds == ComeBack.within)
    let now = Duration.seconds(1_000)
    let ended = now - ComeBack.within
    #expect(IdleRule.answer(busy: false, holding: false, lastEnded: ended, stopsEnd: nil, now: now) == .closed)
    let later = ended + .milliseconds(1)
    let answer = IdleRule.answer(busy: false, holding: false, lastEnded: later, stopsEnd: nil, now: now)
    #expect(answer == .retry(after: .milliseconds(1)))
  }

  @Test("a Stop turns a viewer away for 150 s, past its last try's start and that try's whole dial")
  func stopOutlastsTheTries() {
    #expect(HostService.stopHolds == .seconds(150))
    #expect(HostService.stopHolds >= StallRule.givenUpAfter + ReconnectRule.lasting + LinkDialer.limit)
  }

  @Test("both Macs time their probes by a tick of 50 ms at first, the fastest beat there is")
  func probesAtTheFastestBeat() {
    #expect(ViewerSession.probeInterval == .milliseconds(50))
    #expect(ProbeBeat.interval == .milliseconds(Int(Beat.fastest)))
    #expect(ViewerSession.probeInterval == ProbeBeat.interval)
  }
}
