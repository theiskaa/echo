#if DEBUG
  import EchoWire
  import Foundation
  import Testing

  /// The link bench: the whole picture path between two sessions in this process, over loopback through modelled links,
  /// timed. Left out of the default run, as it takes minutes, uses the hardware encoder and decoder and the network:
  /// `ECHO_LINK_BENCH=1 swift test --filter LinkBench` runs it. `ECHO_LINK_BENCH_OUT` names a file each run's results
  /// line is added to, `ECHO_LINK_BENCH_ARM` labels them, `ECHO_LINK_BENCH_LINKS` picks links by name (all unless
  /// said), `ECHO_LINK_BENCH_REPEATS` repeats each (once unless said), `ECHO_LINK_BENCH_ROUND` numbers them, and
  /// `ECHO_STALL_RELAY` names the built stall relay, which the blackout needs.
  @Suite(.enabled(if: ProcessInfo.processInfo.environment["ECHO_LINK_BENCH"] != nil), .serialized)
  struct LinkBenchTests {
    private static let environment = ProcessInfo.processInfo.environment
    private static let plan: [(BenchScene.Phase, Duration)] = [
      (.still, .milliseconds(1_500)),
      (.keys, .seconds(4)),
      (.scroll, .seconds(4)),
      (.still, .seconds(3)),
      (.video, .seconds(3)),
      (.still, .milliseconds(1_500)),
    ]

    // Each modelled link by name. KB/s is 1,000 bytes a second; the way back carries the pictures.
    private static func links() -> [(String, BenchRun)] {
      let plain = BenchRun(plan: plan)
      func rated(_ rate: Double, delay: Double = 10) -> BenchRun {
        var run = plain
        run.forth = BenchRelay.Way(delay: delay)
        run.back = BenchRelay.Way(rate: rate, delay: delay)
        return run
      }
      var drop = rated(800_000)
      // Tenfold down through the scroll, and back up in the still after it.
      drop.back.changes = [(after: 6, rate: 80_000), (after: 10, rate: 800_000)]
      var returning = rated(2_000_000)
      returning.forth.delay = 110
      var jitter = rated(2_000_000)
      jitter.back.jitter = 40
      var blackout = rated(2_000_000)
      blackout.blackout = environment["ECHO_STALL_RELAY"].map { (after: .seconds(7), lasts: 1.5, relay: $0) }
      var pan = rated(800_000)
      pan.plan = [(.still, .seconds(1)), (.marks, .seconds(4)), (.still, .seconds(2))]
      var pans: [(after: Duration, region: Region)] = []
      for step in 0..<20 {
        let x = UInt16(800 + step * 900)
        if let region = Region(x: x, y: 8_000, width: 30_000, height: 30_000) {
          pans.append((after: .milliseconds(1_000 + step * 150), region: region))
        }
      }
      pan.pans = pans
      // The same parts while the whole screen scrolls, so a picture of a part is always on its way as the next is
      // asked.
      var panScroll = pan
      panScroll.plan = [(.still, .seconds(1)), (.scroll, .seconds(4)), (.still, .seconds(2))]
      // Parts of a still screen, each left long enough to go sharp, as a zoom that comes to rest.
      func zooms(_ rate: Double, every: Int) -> BenchRun {
        var zoom = rated(rate)
        zoom.plan = [(.still, .milliseconds(1_000 + 4 * every))]
        zoom.pans = [800, 18_000, 34_000, 9_000].enumerated()
          .compactMap { step, x in
            Region(x: UInt16(x), y: 8_000, width: 30_000, height: 30_000)
              .map { (after: .milliseconds(1_000 + step * every), region: $0) }
          }
        return zoom
      }
      let zoom = zooms(800_000, every: 2_000)
      // The same on a slow link, where sharp takes more than one step.
      let slowZoom = zooms(200_000, every: 3_000)
      return [
        ("lan", plain), ("r800", rated(800_000)), ("r200", rated(200_000)), ("r100", rated(100_000)),
        ("r50", rated(50_000)), ("drop", drop), ("return", returning), ("jitter", jitter), ("blackout", blackout),
        ("pan", pan), ("panscroll", panScroll), ("zoom", zoom),
        ("zoom200", slowZoom),
      ]
    }

    @Test("each modelled link carries the screen's plan, and its glass time, gaps, sharpening and key echo are noted")
    func bench() async throws {
      let names = Self.environment["ECHO_LINK_BENCH_LINKS"] ?? ""
      let list = names.split(separator: ",")
      let wanted = list.isEmpty ? nil : Set(list.map(String.init))
      let repeats = Int(Self.environment["ECHO_LINK_BENCH_REPEATS"] ?? "") ?? 1
      let arm = Self.environment["ECHO_LINK_BENCH_ARM"] ?? "-"
      for round in 1...repeats {
        for (name, run) in Self.links() where wanted?.contains(name) ?? true {
          if name == "blackout", run.blackout == nil {
            continue
          }
          let (outcome, cpu, dropped) = try await run.run()
          let label = Int(Self.environment["ECHO_LINK_BENCH_ROUND"] ?? "") ?? round
          let line = Self.line(arm: arm, link: name, round: label, outcome, cpu: cpu, dropped: dropped)
          Self.write(line)
          #expect(!outcome.shown.isEmpty)
        }
      }
    }

    private static func line(arm: String, link: String, round: Int, _ outcome: BenchOutcome, cpu: Double, dropped: Int)
      -> String
    {
      let glass = outcome.glass
      let gaps = outcome.gaps
      let echoes = outcome.echoes
      let sharp = outcome.sharpAfterScroll.first
      let traffic = outcome.traffic
      let fields: [String] = [
        arm, link, String(round), number(glass.p50), number(glass.p95), String(glass.count), number(gaps.longest),
        String(gaps.over100), sharp.map { $0.after.map(number) ?? "never" } ?? "-",
        sharp.map { String($0.finest) } ?? "-",
        number(BenchOutcome.nearestRank(echoes, 0.5)), number(BenchOutcome.nearestRank(echoes, 0.95)),
        number(echoes.max() ?? .nan), "\(echoes.count)/\(outcome.keysSent.count)", String(traffic.kilobytes),
        String(traffic.frames), String(traffic.shown), String(format: "%.2f", cpu), String(dropped),
        outcome.crops.map { "\($0.shown) \(number($0.first)) \(number($0.sharp))" } ?? "-",
        outcome.typed.map { "\($0.echo) \($0.end)" } ?? "-",
        parts(outcome),
      ]
      return fields.joined(separator: "\t")
    }

    // Each part asked after the first: the encoders made over the run, and, median and p95 over the parts, from the ask
    // to its first picture shown, to sharp, and the encoder's time over its first frame; and how many first frames
    // were of another part.
    private static func parts(_ outcome: BenchOutcome) -> String {
      let parts = outcome.parts
      guard !parts.isEmpty else {
        return "-"
      }
      let spread = { (values: [Double]) in
        let kept = values.filter { !$0.isNaN }
        return "\(number(BenchOutcome.nearestRank(kept, 0.5)))/\(number(BenchOutcome.nearestRank(kept, 0.95)))"
      }
      let never = parts.count { $0.sharp.isNaN }
      return [
        "encoders=\(outcome.encoders)", "first=\(spread(parts.map(\.first)))", "sharp=\(spread(parts.map(\.sharp)))",
        "never=\(never)", "key=\(spread(parts.map(\.keyEncode)))",
        "stale=\(parts.count(where: \.stale))/\(parts.count)",
      ]
      .joined(separator: " ")
    }

    private static func number(_ value: Double) -> String {
      value.isNaN ? "-" : String(Int(value.rounded()))
    }

    private static func write(_ line: String) {
      let data = Data((line + "\n").utf8)
      FileHandle.standardError.write(data)
      guard let path = environment["ECHO_LINK_BENCH_OUT"] else {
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
