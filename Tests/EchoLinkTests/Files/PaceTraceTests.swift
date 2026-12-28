import Testing

@testable import EchoLink

struct PaceTraceTests {
  private static let second: UInt64 = 1_000_000_000

  @Test("a second's entry is written once a second has passed since the last, with the rate, what went, queue and cuts")
  func seconds() {
    var pace = SidePace()
    var trace = PaceTrace(cuts: pace.cuts)
    trace.note(pace, wire: 0, at: Self.second)
    trace.note(pace, wire: 500_000, at: Self.second + Self.second / 2)
    #expect(trace.lines.isEmpty)
    trace.note(pace, wire: 1_000_000, at: 2 * Self.second)
    for at in 0..<40 {
      pace.heard(20_000_000 + UInt64(at) * 1_000_000, at: 2 * Self.second + UInt64(at) * 10_000_000)
    }
    trace.note(pace, wire: 3_000_000, at: 4 * Self.second)
    trace.note(pace, wire: 2_000_000, at: 5 * Self.second)
    let expected = [
      "\(SidePace().bytesPerSecond / 1000)/1000 q-/\(SidePace().target / 1_000_000)+- c0",
      "\(pace.bytesPerSecond / 1000)/1000 q\(pace.queue.map { "\($0 / 1_000_000)" } ?? "-")/"
        + "\(pace.target / 1_000_000)+\(pace.base.map { "\($0 / 1_000_000)" } ?? "-") c\(pace.cuts)",
      "\(pace.bytesPerSecond / 1000)/0 q\(pace.queue.map { "\($0 / 1_000_000)" } ?? "-")/"
        + "\(pace.target / 1_000_000)+\(pace.base.map { "\($0 / 1_000_000)" } ?? "-") c0",
    ]
    #expect(trace.lines == ["0: " + expected.joined(separator: " ")])
    #expect(trace.lines == ["0: 250/1000 q-/30+- c0 250/1000 q19/30+37 c0 250/0 q19/30+37 c0"])
  }

  @Test("a long transfer's seconds go in lines short enough to be kept whole, each after the second it starts at")
  func longTransfer() {
    var pace = SidePace()
    // A queue seconds long over a slow link, and all a fast one carries: the longest entries.
    for at in 0..<200 {
      pace.heard((at < 100 ? 100 : 9_000) * 1_000_000, at: UInt64(at) * 10_000_000)
    }
    var trace = PaceTrace(cuts: 0)
    for second in 0...UInt64(1_000 + PaceTrace.perLine) {
      trace.note(pace, wire: second * 200_000_000, at: (second + 2) * Self.second)
    }
    #expect(trace.lines.count == 1_030 / PaceTrace.perLine + 1)
    #expect(trace.lines[1].hasPrefix("\(PaceTrace.perLine): "))
    let words = "Files paced, rate/sent KB/s, queue/target+base ms, cuts, from second "
    #expect(trace.lines.allSatisfy { words.utf8.count + $0.utf8.count < 1_024 })
  }
}
