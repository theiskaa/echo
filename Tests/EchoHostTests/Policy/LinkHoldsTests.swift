import Foundation
import Testing

@testable import EchoHost

/// The schedule against each modelled link a tuning change is judged on, told as one line each: left out of the
/// default run, as it asserts nothing and only reports. `ECHO_LINK_BENCH=1 swift test --filter LinkHolds` runs it;
/// `ECHO_LINK_BENCH_OUT` names a file the lines are added to and `ECHO_LINK_BENCH_ARM` labels them.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["ECHO_LINK_BENCH"] != nil))
struct LinkHoldsTests {
  private static let environment = ProcessInfo.processInfo.environment
  private static let millisecond: UInt64 = 1_000_000
  private static let scroll = 2_400_000
  private static let typing = 40 * 40

  private static func holds() -> [(String, ModelledLink, Int, UInt64)] {
    var drop = ModelledLink(bytesPerSecond: 800_000, oneWay: 10 * millisecond)
    drop.slows = (6, 80_000)
    drop.recovers = 10
    var back = ModelledLink(bytesPerSecond: 2_000_000, oneWay: 5 * millisecond)
    back.backDelay = 100 * millisecond
    var jitter = ModelledLink(bytesPerSecond: 2_000_000, oneWay: 5 * millisecond)
    jitter.radio = ModelledLink.Radio(holds: 1...40, longEvery: 1_000, longHolds: 40...40)
    return [
      ("m50", ModelledLink(bytesPerSecond: 50_000, oneWay: 10 * millisecond), scroll, 12),
      ("m100", ModelledLink(bytesPerSecond: 100_000, oneWay: 10 * millisecond), scroll, 12),
      ("m200", ModelledLink(bytesPerSecond: 200_000, oneWay: 10 * millisecond), scroll, 12),
      ("m800", ModelledLink(bytesPerSecond: 800_000, oneWay: 10 * millisecond), scroll, 12),
      ("m200keys", ModelledLink(bytesPerSecond: 200_000, oneWay: 10 * millisecond), typing, 12),
      ("mdrop", drop, scroll, 16),
      ("mreturn", back, scroll, 12),
      ("mjitter", jitter, scroll, 12),
    ]
  }

  @Test("each modelled link's frames, delay, longest gap and time to sharp text are told")
  func report() throws {
    let arm = Self.environment["ECHO_LINK_BENCH_ARM"] ?? "run"
    var lines: [String] = []
    for (name, link, changed, seconds) in Self.holds() {
      let run = link.scroll(changed: changed, seconds: seconds)
      let fields = [
        arm, name, String(format: "%.1f", run.framesPerSecond), String(Int(run.delay)), String(Int(run.slowDelay)),
        String(Int(run.worstDelay)), String(Int(run.longestGap)), String(run.qp),
        run.sharpAfter.map { String(Int($0)) } ?? "never", String(run.deepest),
      ]
      lines.append(fields.joined(separator: "\t"))
    }
    let text = lines.joined(separator: "\n") + "\n"
    FileHandle.standardError.write(Data(text.utf8))
    if let path = Self.environment["ECHO_LINK_BENCH_OUT"] {
      if !FileManager.default.fileExists(atPath: path) {
        FileManager.default.createFile(atPath: path, contents: nil)
      }
      let file = try FileHandle(forWritingTo: URL(fileURLWithPath: path))
      defer { try? file.close() }
      try file.seekToEnd()
      try file.write(contentsOf: Data(text.utf8))
    }
  }
}
