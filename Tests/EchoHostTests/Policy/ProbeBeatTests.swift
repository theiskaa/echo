import EchoWire
import Testing

@testable import EchoHost

struct ProbeBeatTests {
  @Test("the picture hears one probe in five, a quarter second apart, as its pacing was tuned on")
  func beat() {
    let probes: ClosedRange<UInt32> = 1...10
    let timing = probes.filter(ProbeBeat.timesPicture)
    #expect(timing == [5, 10])
    #expect(ProbeBeat.interval * (timing[1] - timing[0]) == .milliseconds(250))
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
