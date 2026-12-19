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
    #expect(trace.line == "")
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
    #expect(trace.line == expected.joined(separator: " "))
    #expect(trace.line == "250/1000 q-/30+- c0 250/1000 q19/30+37 c0 250/0 q19/30+37 c0")
  }
}
