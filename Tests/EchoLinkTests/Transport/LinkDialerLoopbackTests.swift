#if DEBUG
  import EchoTestSupport
  import EchoWire
  import Testing

  @testable import EchoLink

  /// The dialer against a listener over this Mac's loopback: what only Network can show.
  @Suite(.enabled(if: Loopback.isAsked))
  struct LinkDialerLoopbackTests {
    private typealias Listening = LinkListenerLoopbackTests

    private static let viewer = Identity.sample("viewer")
    private static let host = Identity.sample("host")

    // Runs `test` with the port a shared Mac listens on here, and the links it was dialled as it is given them, each
    // session lasting until its connection ends.
    private static func withSharedMac(
      _ test: (_ port: UInt16, _ sessions: AsyncStream<Link>) async throws -> Void
    ) async throws {
      let port = UInt16.random(in: 40_000...60_000)
      let (sessions, begun) = AsyncStream.makeStream(of: Link.self)
      // Unstructured: the listener runs beside the dials and is cancelled as the test ends.
      let listening = Task {
        defer { begun.finish() }
        try await Listening.listener(as: host, on: port, pairing: true)
          .run { link in
            begun.yield(link)
            await link.untilClosed()
          }
      }
      defer { listening.cancel() }
      try await test(port, sessions)
    }

    private static func dial(_ port: UInt16, keeping kept: KeptParts) async throws -> Link {
      try await Listening.dial("127.0.0.1", port: port, as: viewer, keeping: kept)
    }

    private static func ask(_ port: UInt16, keeping kept: KeptParts) async -> ProbeAnswer {
      let call = LinkDialer.Call(name: "host", identity: viewer, expecting: nil)
      return await LinkDialer.ask("127.0.0.1", port: port, call, clock: Listening.clock, keptBy: kept)
    }

    @Test(
      "a dial's three lanes are kept from the moment they open where streams are, and none where they aren't",
      .timeLimit(.minutes(1)),
      arguments: Listening.rules
    )
    func lanesKept(forGood: Bool) async throws {
      let kept = Listening.kept(forGood)
      try await Self.withSharedMac { port, _ in
        let link = try await Self.dial(port, keeping: kept)
        #expect(kept.count == (forGood ? 3 : 0))
        link.discard()
      }
    }

    @Test(
      "where streams are kept, a link its viewer is done with ends for the shared Mac at once, though still held",
      .timeLimit(.minutes(1))
    )
    func discarded() async throws {
      try await Self.withSharedMac { port, sessions in
        var sessions = sessions.makeAsyncIterator()
        let link = try await Self.dial(port, keeping: Listening.kept(true))
        let shared = try #require(await sessions.next())
        link.discard()
        // Its pings would keep the connection up for good otherwise.
        await shared.untilClosed()
        withExtendedLifetime(link) {}
      }
    }

    @Test(
      "a link nothing holds any more ends for the shared Mac though nobody discarded it, its streams kept or not",
      .timeLimit(.minutes(1)),
      arguments: Listening.rules
    )
    func dropped(forGood: Bool) async throws {
      try await Self.withSharedMac { port, sessions in
        var sessions = sessions.makeAsyncIterator()
        var link: Link? = try await Self.dial(port, keeping: Listening.kept(forGood))
        let shared = try #require(await sessions.next())
        #expect(link?.hasEnded == false)
        link = nil
        await shared.untilClosed()
      }
    }

    @Test(
      "where streams are kept, a read given up on never reaches Network, so its lane still carries both ways",
      .timeLimit(.minutes(1))
    )
    func readGivenUp() async throws {
      try await Self.withSharedMac { port, sessions in
        var sessions = sessions.makeAsyncIterator()
        let link = try await Self.dial(port, keeping: Listening.kept(true))
        let shared = try #require(await sessions.next())
        let (heard, hear) = AsyncStream.makeStream(of: ControlMessage.self)
        // Unstructured: reads beside the test, which cancels it with its next read under way.
        let reading = Task {
          while let message = try? await link.control.receive() {
            hear.yield(message)
          }
        }
        let notice = ControlMessage.notice(.locked)
        try await shared.control.send(notice)
        var hearing = heard.makeAsyncIterator()
        #expect(await hearing.next() == notice)
        reading.cancel()
        await reading.value
        let probe = ControlMessage.clockProbe(ClockProbe(id: 1, sent: 0))
        try await link.control.send(probe)
        #expect(try await shared.control.receive() == probe)
        try await shared.control.send(notice)
        #expect(!link.hasEnded)
        link.discard()
      }
    }

    @Test(
      "a hundred visits this Mac ends while it reads never stop it, as each could on macOS 26.2 (2026-12-23)",
      .timeLimit(.minutes(2)),
      arguments: Listening.rules
    )
    func visitsEnded(forGood: Bool) async throws {
      let kept = Listening.kept(forGood)
      try await Self.withSharedMac { port, sessions in
        var sessions = sessions.makeAsyncIterator()
        for _ in 0..<100 {
          let link = try await Self.dial(port, keeping: kept)
          let shared = try #require(await sessions.next())
          await withTaskGroup(of: Void.self) { lanes in
            lanes.addTask {
              while (try? await link.control.receive()) != nil {}
            }
            lanes.addTask {
              while (try? await link.video.receive()) != nil {}
            }
            try? await shared.control.send(.notice(.locked))
            lanes.cancelAll()
          }
          link.discard()
        }
      }
    }

    @Test(
      "a look brings back a sharing Mac's key, starts no session there and leaves nothing kept here",
      .timeLimit(.minutes(1)),
      arguments: Listening.rules
    )
    func looked(forGood: Bool) async throws {
      let kept = Listening.kept(forGood)
      try await Self.withSharedMac { port, sessions in
        var sessions = sessions.makeAsyncIterator()
        // Dialled first, so the shared Mac is known to listen.
        let first = try await Self.dial(port, keeping: Listening.kept(forGood))
        _ = try #require(await sessions.next())
        for _ in 0..<20 {
          #expect(await Self.ask(port, keeping: kept) == .sharing(Self.host.keyHash))
        }
        #expect(kept.count == 0)
        // The next session is this dial's, so no look before it began one.
        let last = try await Listening.dial("127.0.0.1", port: port, as: .sample("last"))
        #expect(try #require(await sessions.next()).peer == last.local)
        first.discard()
        last.discard()
      }
    }

    @Test(
      "a look where nothing listens gives no answer, and stops nothing as it is given up on its way",
      .timeLimit(.minutes(1)),
      arguments: Listening.rules
    )
    func lookedAtNothing(forGood: Bool) async {
      let port = UInt16.random(in: 40_000...60_000)
      #expect(await Self.ask(port, keeping: Listening.kept(forGood)) == .noAnswer)
    }
  }
#endif
