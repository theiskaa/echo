import EchoWire
import Testing

@testable import EchoHost

struct ProbeBeatTests {
  @Test("the picture hears a probe every quarter second, as its pacing was tuned on, whether or not a transfer goes")
  func beat() {
    let ticks: ClosedRange<UInt32> = 1...10
    #expect(ticks.filter(ProbeBeat.timesPicture) == [5, 10])
    #expect(ProbeBeat.pictureInterval == .milliseconds(250))
  }

  @Test("only the probes that time the picture go while no transfer does, and one each tick while one does")
  func probes() {
    let ticks: ClosedRange<UInt32> = 1...10
    #expect(ticks.filter { ProbeBeat.probes($0, sendingSide: false) } == [5, 10])
    #expect(ticks.filter { ProbeBeat.probes($0, sendingSide: true) } == Array(ticks))
  }

  @Test("the path is logged every ten seconds, by a tick that probes at either beat")
  func health() {
    let ticks: ClosedRange<UInt32> = 1...400
    let logs = ticks.filter(ProbeBeat.logsHealth)
    #expect(logs == [200, 400])
    #expect(ProbeBeat.interval * 200 == .seconds(10))
    #expect(logs.allSatisfy { ProbeBeat.probes($0, sendingSide: false) })
  }

  @Test("this Mac rests while the viewer's beat is above 50 and no side bytes go")
  func rests() throws {
    let quiet = try #require(Beat(every: 200))
    let slowest = try #require(Beat(every: Beat.slowest))
    #expect(ProbeBeat.rests(beat: quiet, sendingSide: false))
    #expect(ProbeBeat.rests(beat: slowest, sendingSide: false))
  }

  @Test("a beat of 50 ends the rest")
  func fastBeat() throws {
    let fastest = try #require(Beat(every: Beat.fastest))
    #expect(!ProbeBeat.rests(beat: fastest, sendingSide: false))
  }

  @Test("side bytes end the rest")
  func sideBytes() throws {
    let quiet = try #require(Beat(every: 1_000))
    #expect(!ProbeBeat.rests(beat: quiet, sendingSide: true))
  }

  @Test("a session that never hears a beat never rests")
  func noBeat() {
    #expect(!ProbeBeat.rests(beat: nil, sendingSide: false))
  }

  @Test("a slower beat rests only while none of this Mac's sound goes, and rests again once it is muted")
  func soundEndsTheRest() throws {
    let quiet = try #require(Beat(every: 200))
    #expect(!ProbeBeat.rests(beat: quiet, sendingSide: false, hearing: true))
    #expect(ProbeBeat.rests(beat: quiet, sendingSide: false, hearing: false))
    #expect(!ProbeBeat.rests(beat: quiet, sendingSide: true, hearing: true))
    let fastest = try #require(Beat(every: Beat.fastest))
    #expect(!ProbeBeat.rests(beat: fastest, sendingSide: false, hearing: false))
    #expect(!ProbeBeat.rests(beat: nil, sendingSide: false, hearing: true))
  }
}
