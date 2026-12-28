#if DEBUG
  import EchoTestSupport
  import EchoWire
  import Foundation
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
      keeping kept: KeptParts = Listening.kept(true),
      _ test: (_ port: UInt16, _ sessions: AsyncStream<Link>) async throws -> Void
    ) async throws {
      let port = Loopback.port()
      let (sessions, begun) = AsyncStream.makeStream(of: Link.self)
      // Unstructured: the listener runs beside the dials and is cancelled as the test ends.
      let listening = Task {
        defer { begun.finish() }
        try await Listening.listener(as: host, on: port, keeping: kept, pairing: true)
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
        // A first try whose time ran out on a busy Mac leaves the lanes it opened too.
        #expect(forGood ? kept.count >= 3 : kept.count == 0)
        link.discard()
      }
    }

    @Test(
      "a link its viewer is done with ends for the shared Mac at once, though still held, its streams kept or not",
      .timeLimit(.minutes(1)),
      arguments: Listening.rules
    )
    func discarded(forGood: Bool) async throws {
      try await Self.withSharedMac { port, sessions in
        var sessions = sessions.makeAsyncIterator()
        let link = try await Self.dial(port, keeping: Listening.kept(forGood))
        let shared = try #require(await sessions.next())
        link.discard()
        #expect(link.hasEnded)
        // Its pings would keep the connection up for good otherwise.
        await shared.untilClosed()
        withExtendedLifetime(link) {}
      }
    }

    @Test(
      "a link nothing holds any more ends for the shared Mac though nobody discarded it, even one that heard sound",
      .timeLimit(.minutes(1)),
      arguments: Listening.rules
    )
    func dropped(forGood: Bool) async throws {
      try await Self.withSharedMac { port, sessions in
        var sessions = sessions.makeAsyncIterator()
        var link: Link? = try await Self.dial(port, keeping: Listening.kept(forGood))
        let shared = try #require(await sessions.next())
        #expect(await link?.datagrams.open() == true)
        #expect(link?.hasEnded == false)
        link = nil
        await shared.untilClosed()
      }
    }

    @Test(
      "a datagram asked for by a cancelled task isn't read, as Network would end the channel for every read after",
      .timeLimit(.minutes(1))
    )
    func datagramUnread() async throws {
      try await Self.withSharedMac { port, sessions in
        var sessions = sessions.makeAsyncIterator()
        let link = try await Self.dial(port, keeping: Listening.kept(false))
        let shared = try #require(await sessions.next())
        #expect(await link.datagrams.open())
        await withTaskGroup(of: Void.self) { group in
          group.cancelAll()
          group.addTask {
            await #expect(throws: LinkError.closed) {
              try await link.datagrams.receive()
            }
          }
        }
        let datagram = Data(repeating: 7, count: 200)
        // More than one, as a datagram may be lost.
        for _ in 0..<5 {
          try await shared.datagrams.send(datagram)
        }
        #expect(try await link.datagrams.receive() == datagram)
        link.discard()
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
      "a hundred visits this Mac ends while it reads never stop it, as each did on macOS 26.2, and leave no weight",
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
        await eventually(turns: 50_000_000) { kept.bytes == 0 }
      }
    }

    @Test(
      "a look brings back a sharing Mac's key, and leaves that Mac no session and no stream to keep",
      .timeLimit(.minutes(1)),
      arguments: Listening.rules,
      Listening.rules
    )
    func looked(forGood: Bool, keptThere: Bool) async throws {
      let kept = Listening.kept(forGood)
      let there = Listening.kept(keptThere)
      try await Self.withSharedMac(keeping: there) { port, sessions in
        var sessions = sessions.makeAsyncIterator()
        // Dialled first, so the shared Mac is known to listen.
        let first = try await Self.dial(port, keeping: Listening.kept(forGood))
        _ = try #require(await sessions.next())
        for _ in 0..<20 {
          #expect(await Self.ask(port, keeping: kept) == .sharing(Self.host.keyHash))
        }
        #expect(kept.count == (forGood ? 20 : 0))
        // The next session is this dial's, so no look before it began one.
        let last = try await Listening.dial("127.0.0.1", port: port, as: .sample("last"))
        #expect(try #require(await sessions.next()).peer == last.local)
        // Every stream that Mac keeps weighs as a lane does, so these are the two dials' own, however many connections
        // a handshake repeated under load left beside them.
        let connections = there.count * EndedConnections.connection
        let streams = (there.bytes - connections) / (EndedConnections.lane - EndedConnections.connection)
        #expect(streams == (keptThere ? 2 * 3 : 0))
        first.discard()
        last.discard()
      }
    }

    @Test(
      "looks given up at once never stop this Mac, as Network does when their connection was only started",
      .timeLimit(.minutes(1)),
      arguments: Listening.rules
    )
    func lookGivenUp(forGood: Bool) async {
      let kept = Listening.kept(forGood)
      // Where nothing listens: one queue of Network's serves every connection here, and the handshakes these would
      // leave a listener kept the other tests' dials waiting past their time.
      let port = Loopback.port()
      await withTaskGroup(of: Void.self) { group in
        for _ in 0..<8 {
          group.addTask {
            for _ in 0..<60 {
              // Unstructured: given up on its way, as a panel that closes gives it up, and waited for.
              let look = Task { await Self.ask(port, keeping: kept) }
              try? await Listening.clock.sleep(for: .microseconds(.random(in: 0...300)))
              look.cancel()
              _ = await look.value
            }
          }
        }
      }
    }

    @Test(
      "a Mac looked at with any key is still refused by a dial and a look that expect another",
      .timeLimit(.minutes(1))
    )
    func otherKeyAfterLook() async throws {
      try await Self.withSharedMac { port, sessions in
        var sessions = sessions.makeAsyncIterator()
        // Dialled first, so the shared Mac is known to listen.
        let first = try await Self.dial(port, keeping: Listening.kept(false))
        _ = try #require(await sessions.next())
        #expect(await Self.ask(port, keeping: Listening.kept(false)) == .sharing(Self.host.keyHash))
        let call = LinkDialer.Call(name: "host", identity: Self.viewer, expecting: .sample("other"))
        await #expect(throws: LinkError.otherKey("host")) {
          try await LinkDialer.dial(
            "127.0.0.1",
            port: port,
            call,
            within: .seconds(10),
            clock: Listening.clock,
            keptBy: Listening.kept(false)
          )
        }
        let look = await LinkDialer.ask(
          "127.0.0.1",
          port: port,
          call,
          clock: Listening.clock,
          keptBy: Listening.kept(false)
        )
        #expect(look != .sharing(Self.host.keyHash))
        first.discard()
      }
    }

    @Test(
      "a look where nothing listens gives no answer in its time",
      .timeLimit(.minutes(1)),
      arguments: Listening.rules
    )
    func lookedAtNothing(forGood: Bool) async {
      let port = Loopback.port()
      #expect(await Self.ask(port, keeping: Listening.kept(forGood)) == .noAnswer)
    }
  }
#endif
