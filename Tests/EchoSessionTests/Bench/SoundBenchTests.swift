#if DEBUG
  import EchoLink
  import Foundation
  import Testing

  /// The sound bench: the made-up Mac's music-like sound through the real cutter, Opus, QUIC on loopback through a
  /// modelled link, the viewer's hearing and a made-up device speaker on its own clock, beside the picture, for two
  /// minutes a link. Left out of the default run: `ECHO_SOUND_BENCH=1 swift test --filter SoundBench` runs it.
  /// `ECHO_SOUND_BENCH_LINKS` picks links by name (all unless said), `ECHO_SOUND_BENCH_SECONDS` sets each run's
  /// length, `ECHO_SOUND_BENCH_ARM` labels the lines, and `ECHO_SOUND_BENCH_OUT` names a file each line is added to.
  @Suite(.enabled(if: ProcessInfo.processInfo.environment["ECHO_SOUND_BENCH"] != nil), .serialized)
  struct SoundBenchTests {
    private static let environment = ProcessInfo.processInfo.environment

    // Each modelled link by name, the way back carrying sound and pictures, and the kind of link the viewer reads.
    private static func links(seconds: Int) -> [(String, BenchRun)] {
      let still: [(BenchScene.Phase, Duration)] = [(.still, .seconds(seconds))]
      func run(
        _ interface: LinkInterface,
        delay: Double,
        jitter: Double = 0,
        stalls: (every: Double, most: Double)? = nil,
        rate: Double? = nil,
        plan: [(BenchScene.Phase, Duration)] = still
      ) -> BenchRun {
        var run = BenchRun(plan: plan)
        run.forth = BenchRelay.Way(delay: delay, jitter: jitter)
        run.back = BenchRelay.Way(rate: rate, delay: delay, jitter: jitter)
        run.back.stalls = stalls
        run.forth.stalls = stalls
        run.interface = interface
        run.sound = BenchSound()
        return run
      }
      // A picture that keeps changing, for sound sent beside a busy picture.
      let busy: [(BenchScene.Phase, Duration)] = [(.video, .seconds(seconds))]
      return [
        ("wired", run(.wired, delay: 1)),
        ("wifi", run(.wifi, delay: 3, jitter: 8, stalls: (every: 2, most: 90))),
        ("wifi-busy", run(.wifi, delay: 3, jitter: 8, stalls: (every: 2, most: 90), rate: 3_000_000, plan: busy)),
        // An address of no known kind, as a far relayed path reads: the poor path's sound.
        ("far", run(.other, delay: 68, jitter: 15, stalls: (every: 3, most: 150))),
      ]
    }

    @Test("music-like sound over each modelled link is heard, and its gaps, clicks and the hearing's counts noted")
    func bench() async throws {
      let names = Self.environment["ECHO_SOUND_BENCH_LINKS"] ?? ""
      let list = names.split(separator: ",")
      let wanted = list.isEmpty ? nil : Set(list.map(String.init))
      let seconds = Int(Self.environment["ECHO_SOUND_BENCH_SECONDS"] ?? "") ?? 120
      let arm = Self.environment["ECHO_SOUND_BENCH_ARM"] ?? "-"
      for (name, run) in Self.links(seconds: seconds) where wanted?.contains(name) ?? true {
        _ = try await run.run()
        let heard = try #require(run.sound?.outcome())
        Self.write(Self.line(arm: arm, link: name, heard))
        // Heard for nearly the whole run, so a run that never played or stopped early doesn't pass.
        #expect(heard.seconds > 0.9 * Double(seconds))
      }
    }

    private static func line(arm: String, link: String, _ heard: BenchSound.Heard) -> String {
      let counts = heard.counts
      let fields: [String] = [
        arm, link, String(format: "%.1f s", heard.seconds), "gaps \(heard.gaps)",
        String(format: "%.0f ms silent", heard.gapMilliseconds), "clicks \(heard.clicks)", "missed \(heard.missed)",
        "underruns \(counts.map { String($0.underruns) } ?? "-")",
        "trimmed \(counts.map { String($0.trimmed) } ?? "-") ms",
        "concealed \(counts.map { String($0.concealed) } ?? "-") ms",
        "dropped \(counts.map { String($0.dropped) } ?? "-")",
        "arrived \(counts.map { String($0.arrived) } ?? "-")",
        "waiting \(counts.map { "\($0.waiting)/\($0.target)" } ?? "-") ms",
      ]
      return fields.joined(separator: "\t")
    }

    private static func write(_ line: String) {
      let data = Data((line + "\n").utf8)
      FileHandle.standardError.write(data)
      guard let path = environment["ECHO_SOUND_BENCH_OUT"] else {
        return
      }
      if !FileManager.default.fileExists(atPath: path) {
        FileManager.default.createFile(atPath: path, contents: nil)
      }
      if let handle = FileHandle(forWritingAtPath: path) {
        handle.seekToEndOfFile()
        handle.write(data)
        try? handle.close()
      }
    }
  }
#endif
