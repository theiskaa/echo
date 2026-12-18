#if DEBUG
  import CoreVideo
  import Darwin
  import EchoTestSupport
  import EchoWire
  import Foundation
  import Synchronization

  @testable import EchoHost
  @testable import EchoLink
  @testable import EchoViewer

  /// One bench run: the real picture, encoder, QUIC link, decoder and session on both ends, in one process over
  /// loopback, through a relay that models the link, with the made-up screen playing a plan and the viewer typing on
  /// it. Nothing touches this Mac's own screen, windows or input: the screen is drawn, and input is only noted.
  struct BenchRun {
    /// What the screen does, in order, and for how long.
    var plan: [(BenchScene.Phase, Duration)]
    /// The link, each way.
    var forth = BenchRelay.Way(delay: 1)
    var back = BenchRelay.Way(delay: 1)
    /// A blackout of both ways, by the stall relay, this far into the plan for this long, instead of the modelled link.
    var blackout: (after: Duration, lasts: Double, relay: String)?
    /// Viewports the viewer tells while the plan plays: this far in, a part of the screen to show, as a map is dragged.
    var pans: [(after: Duration, region: Region)] = []
    /// A key typed this often while the screen takes keys.
    var keyEvery = Duration.milliseconds(250)
    /// Sound from the made-up Mac, asked for once the first picture shows; none unless said.
    var sound: BenchSound?
    /// The kind of link the viewer reads its path as, which picks the sound's profile; loopback's own unless said.
    var interface: LinkInterface?

    private static let size = (width: 2560, height: 1440)

    /// Runs it.
    ///
    /// - Returns: What it measured, and the CPU time the process spent meanwhile, in seconds.
    func run() async throws -> (BenchOutcome, cpu: Double, dropped: Int) {
      let clock = ContinuousClock()
      let ledger = BenchLedger()
      let scene = BenchScene(width: Self.size.width, height: Self.size.height)
      let picture = Picture(hiding: HiddenWindows(), showingPointer: false, streaming: Self.streaming(scene, ledger))
      let capturing = Self.capturing(picture)
      let posting = Self.posting(scene, ledger)
      let port = UInt16.random(in: 40_000...50_000)
      let listener = LinkListener(
        identity: Identity.sample("bench host"),
        advert: nil,
        port: port,
        paired: { _ in true },
        pace: DoorPace(),
        kept: EndedConnections.kept,
        clock: ContinuousClock()
      )
      let admits = sound != nil
      let serving = Task {
        try await listener.run { link in
          // Sound is asked only of a Mac that let the viewer in and welcomed it again.
          if admits {
            let known = Approval(begin: { true }, ask: { _ in true }, remember: { _ in })
            let pause: @Sendable (Duration) async throws -> Void = { try await clock.sleep(for: $0) }
            _ = try? await Admission.admit(link, as: "bench host", paired: true, approval: known, pause: pause)
          }
          try? await HostSession.run(
            link,
            capturing: capturing,
            posting: posting,
            sounding: sound?.sounding ?? .none,
            mayControl: true,
            pause: { try await clock.sleep(for: $0) },
            ended: AsyncStream { _ in },
            told: { _ in }
          )
        }
      }
      defer { serving.cancel() }
      let relay = BenchRelay(to: port, forth: forth, back: back)
      let stall = try blackout.map { try Self.stallRelay($0.relay, to: port) }
      defer {
        relay?.stop()
        stall?.process.terminate()
      }
      relay?.run()
      let dialled = stall?.port ?? relay?.port ?? port
      let viewer = ViewerSession(
        identity: Identity.sample("bench viewer"),
        name: "bench",
        device: .mac,
        store: PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make()),
        clock: ContinuousClock(),
        copied: { _ in },
        soundOutput: sound?.output ?? .none,
        awake: .activities,
        report: { _ in }
      )
      let display = BenchDisplay(hertz: 60, ledger: ledger)
      await viewer.show(with: display.sink)
      viewer.resize(Viewport(display: 1, width: UInt32(Self.size.width), height: UInt32(Self.size.height)))
      try await clock.sleep(for: .milliseconds(300))
      let dialledLink = try await LinkDialer.dial(
        "127.0.0.1",
        port: dialled,
        name: "bench host",
        identity: Identity.sample("bench viewer"),
        expecting: nil,
        within: .seconds(10)
      )
      let link = interface.map { dialledLink.reporting($0) } ?? dialledLink
      if admits {
        let pause: @Sendable (Duration) async throws -> Void = { try await clock.sleep(for: $0) }
        _ = try await Admission.enter(
          link,
          calling: "bench host",
          as: "bench",
          device: .mac,
          knowsMac: true,
          pause: pause
        ) { _ in
          true
        }
      }
      let watching = Task { try await viewer.run(link, name: "bench") }
      defer {
        watching.cancel()
        link.discard()
      }
      // The plan starts once the first picture is on the screen and the link has settled a little.
      for _ in 0..<500 where ledger.isBlank {
        try await clock.sleep(for: .milliseconds(10))
      }
      try await clock.sleep(for: .seconds(1))
      if sound != nil {
        // The press counts once the session reads its picture as live; asked again until sound arrives.
        for _ in 0..<50 where (viewer.soundCounts?.arrived ?? 0) == 0 {
          viewer.wantSound(true)
          try await clock.sleep(for: .milliseconds(200))
        }
        sound?.begin()
      }
      relay?.begin()
      let before = Self.cpu()
      async let panned: Void = pan(viewer, ledger, from: clock.now, on: clock)
      async let stalled: Void = stallAt(stall?.process, from: clock.now, on: clock)
      for (phase, lasts) in plan {
        ledger.phase(phase, at: HostTime.now())
        scene.play(phase)
        guard phase == .keys else {
          try await clock.sleep(for: lasts)
          continue
        }
        let until = clock.now.advanced(by: lasts)
        while clock.now < until {
          if let down = Key(code: 0, down: true, modifiers: []), let up = Key(code: 0, down: false, modifiers: []) {
            ledger.keySent(at: HostTime.now())
            viewer.send(.key(down))
            viewer.send(.key(up))
          }
          try await clock.sleep(for: keyEvery)
        }
      }
      try await panned
      try await stalled
      let end = HostTime.now()
      let cpu = Self.cpu() - before
      sound?.keep(viewer.soundCounts)
      return (ledger.outcome(end: end), cpu, (relay?.dropped.back ?? 0) + (relay?.dropped.forth ?? 0))
    }

    private func pan(
      _ viewer: ViewerSession,
      _ ledger: BenchLedger,
      from start: ContinuousClock.Instant,
      on clock: ContinuousClock
    )
      async throws
    {
      for (after, region) in pans {
        let wait = start.advanced(by: after) - clock.now
        if wait > .zero {
          try await clock.sleep(for: wait)
        }
        let width = UInt32(Double(region.width) / 65_535 * Double(Self.size.width))
        let height = UInt32(Double(region.height) / 65_535 * Double(Self.size.height))
        let origin = BenchCapture.origin(of: region, width: Self.size.width, height: Self.size.height)
        ledger.asked(at: HostTime.now(), origin: origin)
        viewer.resize(Viewport(display: 1, width: width & ~1, height: height & ~1, region: region))
      }
    }

    private func stallAt(_ process: Process?, from start: ContinuousClock.Instant, on clock: ContinuousClock)
      async throws
    {
      guard let process, let blackout, let input = process.standardInput as? Pipe else {
        return
      }
      let wait = start.advanced(by: blackout.after) - clock.now
      if wait > .zero {
        try await clock.sleep(for: wait)
      }
      input.fileHandleForWriting.write(Data("\(blackout.lasts)\n".utf8))
    }

    // The stall relay, already built, between the viewer and the shared Mac.
    private static func stallRelay(_ path: String, to host: UInt16) throws -> (process: Process, port: UInt16) {
      let port = UInt16.random(in: 50_001...60_000)
      let process = Process()
      process.executableURL = URL(fileURLWithPath: path)
      process.arguments = ["127.0.0.1:\(host)", "\(port)"]
      process.standardInput = Pipe()
      process.standardOutput = FileHandle.nullDevice
      try process.run()
      return (process, port)
    }

    private static func cpu() -> Double {
      var usage = rusage()
      getrusage(RUSAGE_SELF, &usage)
      let user = Double(usage.ru_utime.tv_sec) + Double(usage.ru_utime.tv_usec) / 1e6
      let system = Double(usage.ru_stime.tv_sec) + Double(usage.ru_stime.tv_usec) / 1e6
      return user + system
    }

    // The live converter and encoder, each encode noted in the ledger, over the made-up screen.
    private static func streaming(_ scene: BenchScene, _ ledger: BenchLedger) -> Streaming {
      let live = Streaming.live
      return Streaming(
        list: { _ in
          Listing(
            displays: [Listing.Display(id: 1) { (scene.width, scene.height) }],
            hidden: [],
            screen: Screen(displays: [], hidden: [], names: [:])
          )
        },
        open: { plan, queue, deliver, _ in
          BenchCapture(plan, scene: scene, queue: queue, deliver: deliver).stream
        },
        converter: { size in
          guard let convert = live.converter(size) else {
            return nil
          }
          return { picture in
            let converted = convert(picture)
            if let converted, let origin = BenchCapture.origin(of: picture) {
              BenchCapture.mark(converted, origin: origin)
            }
            return converted
          }
        },
        encoder: { size in
          guard let encode = live.encoder(size) else {
            return nil
          }
          ledger.madeEncoder()
          return { picture, request, done in
            ledger.encoding(request, of: BenchCapture.origin(of: picture))
            encode(picture, request) { frame in
              if let frame {
                ledger.encoded(generation: frame.generation, id: frame.id, at: frame.encodedAt, bytes: frame.bytes)
              }
              done(frame)
            }
          }
        },
        now: live.now,
        pause: live.pause
      )
    }

    private static func capturing(_ picture: Picture) -> Capturing {
      let streams = picture.attach()
      return Capturing(
        displays: {
          Displays(firstOf: [
            DisplayInfo(
              id: 1,
              name: "Bench",
              pixelWidth: UInt32(size.width),
              pixelHeight: UInt32(size.height),
              pointWidth: UInt32(size.width / 2),
              pointHeight: UInt32(size.height / 2)
            )
          ])
        },
        start: { viewport, _ async throws(HostError) in try await picture.start(for: viewport, by: streams.number) },
        acknowledged: { picture.hear(.acknowledged($0, at: $1)) },
        probed: { picture.hear(.probed($0, oneWay: $1, at: $2)) },
        dropped: { picture.hear(.dropped($0)) },
        blocked: { picture.hear(.blocked(at: $0)) },
        sideSent: { picture.hear(.sideSent($0, at: $1)) },
        keyFrame: { picture.hear(.keyFrame($0)) },
        cap: { picture.hear(.cap($0, from: streams.number)) },
        finish: { await picture.finish() },
        frames: streams.frames,
        notices: streams.notices,
        displayChanges: AsyncStream { _ in },
        restarts: streams.restarts,
        keep: nil
      )
    }

    private static func posting(_ scene: BenchScene, _ ledger: BenchLedger) -> Posting {
      // Unlocked from the start, as sound waits until the lock is read.
      let (locks, told) = AsyncStream<LockNotice>.makeStream()
      told.yield(LockNotice(locked: false, number: 1))
      return Posting(
        post: { message in
          if case .key(let key) = message, key.down {
            ledger.keyPosted(at: HostTime.now())
            scene.typed()
          }
        },
        show: { _ in },
        mayControl: { true },
        point: { _, _ in nil },
        drop: { _, _ in false },
        copied: { nil },
        again: {},
        drags: .still,
        locks: locks,
        finish: {}
      )
    }
  }
#endif
