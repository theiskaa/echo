#if DEBUG
  import EchoTestSupport
  import EchoWire
  import Foundation
  import Network
  import Testing

  @testable import EchoLink

  /// The listener against real connections over this Mac's loopback: what only Network can show.
  @Suite(.enabled(if: Loopback.isAsked))
  struct LinkListenerLoopbackTests {
    @Test(
      "a stream that ends before its lane byte, as a probe that hangs up at once leaves, can't stop its Mac's lanes",
      .timeLimit(.minutes(1))
    )
    func emptyStream() async throws {
      let host = Identity.sample("host")
      let viewer = Identity.sample("viewer")
      let port = UInt16.random(in: 40_000...60_000)
      let (peers, arrived) = AsyncStream.makeStream(of: KeyHash.self)
      // The sessions end with the listener, so one that can't listen fails the test rather than leaving it waiting.
      let listening = Task {
        defer { arrived.finish() }
        try await Self.listener(as: host, on: port)
          .run { link in arrived.yield(link.peer) }
      }
      defer { listening.cancel() }
      var sessions = peers.makeAsyncIterator()
      // Dialled first, so the listener is known to be up before the probe connects.
      let first = try await Self.dial("127.0.0.1", port: port, as: viewer)
      #expect(await sessions.next() == viewer.keyHash)
      let probe = NetworkConnection<QUIC>(
        to: .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(integerLiteral: port)),
        using: LinkParameters.parameters(viewer) { _ in true }
      )
      let empty = try await probe.openStream()
      try await empty.send(Data(), endOfStream: true)
      // The probe's own lanes come after its empty stream, so its session shows the empty one was read first.
      var lanes = [empty]
      for lane in [Lane.control, .input, .video] {
        let stream = try await probe.openStream()
        try await stream.send(Data([lane.rawValue]))
        lanes.append(stream)
      }
      #expect(await sessions.next() == viewer.keyHash)
      withExtendedLifetime((first, probe, lanes)) {}
    }

    @Test(
      "below macOS 27 the shared Mac keeps every connection it takes, so its last copy never goes inside Network's cleanup",
      .timeLimit(.minutes(1))
    )
    func keepsConnections() async throws {
      let host = Identity.sample("host")
      let viewer = Identity.sample("viewer")
      let port = UInt16.random(in: 40_000...60_000)
      let (peers, arrived) = AsyncStream.makeStream(of: KeyHash.self)
      let kept = KeptParts(most: .max, forGood: true)
      let listening = Task {
        defer { arrived.finish() }
        try await Self.listener(as: host, on: port, keeping: kept)
          .run { link in arrived.yield(link.peer) }
      }
      defer { listening.cancel() }
      var sessions = peers.makeAsyncIterator()
      // Dialled first, so the listener is known to be up before the probes connect.
      let first = try await Self.dial("127.0.0.1", port: port, as: viewer)
      #expect(await sessions.next() == viewer.keyHash)
      let before = kept.count
      // Probes that connect and open a stream they never write to, so the shared Mac is given no stream it could
      // keep, then hang up: their lanes never come, as a probe let go just as it connected leaves it.
      for _ in 0..<3 {
        let probe = NetworkConnection<QUIC>(
          to: .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(integerLiteral: port)),
          using: LinkParameters.parameters(viewer) { _ in true }
        )
        _ = try await probe.openStream()
      }
      await eventually(turns: 50_000_000) { kept.count - before >= 3 }
      withExtendedLifetime(first) {}
    }

    @Test(
      "both Macs count alike what a link carried each way, its lane bytes, side streams and their ends in, on its route",
      .timeLimit(.minutes(1))
    )
    func countedAlike() async throws {
      let port = UInt16.random(in: 40_000...60_000)
      let (links, arrived) = AsyncStream.makeStream(of: Link.self)
      let listening = Task {
        defer { arrived.finish() }
        try await Self.listener(as: Identity.sample("host"), on: port)
          .run { link in
            arrived.yield(link)
            await link.untilClosed()
          }
      }
      defer { listening.cancel() }
      let viewer = try await Self.dial("::1", port: port, as: Identity.sample("viewer"))
      var arriving = links.makeAsyncIterator()
      let host = try #require(await arriving.next())
      var sides = host.fileStreams()
        .makeAsyncIterator()
      let probe = ControlMessage.clockProbe(ClockProbe(id: 1, sent: 0))
      try await viewer.control.send(probe)
      _ = try await host.control.receive()
      let notice = ControlMessage.notice(.locked)
      try await host.control.send(notice)
      _ = try await viewer.control.receive()
      let sending = try await viewer.openFileStream()
      try await sending.send(.accept)
      try await sending.finish()
      let receiving = try #require(await sides.next())
      #expect(try await receiving.next() == .accept)
      #expect(try await receiving.next() == nil)
      try await receiving.finish()
      #expect(try await sending.next() == nil)
      await sending.end()
      await receiving.end()
      // The three lanes' bytes, the probe, the side stream's lane byte, its message and its end; back, the notice and
      // the side stream's end.
      let outward = [1, 1, 1, probe.encoded().count, 1, FileMessage.accept.encoded().count, 0]
      let back = [notice.encoded().count, 0]
      let route = DataCount.Route(ipv6: true, tailnet: false)
      var (sent, heard) = (StreamCount(route: route), StreamCount(route: route))
      for bytes in outward {
        sent.sent(bytes)
        heard.received(bytes)
      }
      for bytes in back {
        heard.sent(bytes)
        sent.received(bytes)
      }
      #expect(viewer.tally.carried == DataCount(sent))
      #expect(host.tally.carried == DataCount(heard))
      #expect(viewer.tally.logLine == "\(DataCount(sent).logLine) over IPv6 on the LAN")
    }

    @Test(
      "where streams are kept, a Mac never let in opens only the streams a connection starts with, as none is let go",
      .timeLimit(.minutes(1))
    )
    func neverLetIn() async throws {
      let port = UInt16.random(in: 40_000...60_000)
      let (links, arrived) = AsyncStream.makeStream(of: Link.self)
      // A session that never takes the file lane's streams, as a Mac waiting at the door has none that does.
      let listening = Task {
        defer { arrived.finish() }
        try await Self.listener(as: Identity.sample("host"), on: port)
          .run { link in
            arrived.yield(link)
            await link.untilClosed()
          }
      }
      defer { listening.cancel() }
      let viewer = try await Self.dial("127.0.0.1", port: port, as: Identity.sample("viewer"))
      var arriving = links.makeAsyncIterator()
      let host = try #require(await arriving.next())
      var opened = 0
      while opened < LinkParameters.streams * 2, let stream = try? await viewer.openFileStream() {
        opened += 1
        await stream.end()
      }
      #expect(opened == LinkParameters.streams - Lane.session.count)
      withExtendedLifetime(host) {}
    }

    @Test(
      "a Mac that was let in goes on opening a stream for each transfer, past those a connection starts with, whether this Mac keeps them or lets them go",
      .timeLimit(.minutes(1)),
      arguments: [true, false]
    )
    func letIn(forGood: Bool) async throws {
      let port = UInt16.random(in: 40_000...60_000)
      let listening = Task {
        try await Self.listener(as: Identity.sample("host"), on: port, keeping: KeptParts(most: .max, forGood: forGood))
          .run { link in
            for await stream in link.fileStreams() {
              await stream.end()
            }
          }
      }
      defer { listening.cancel() }
      let viewer = try await Self.dial("127.0.0.1", port: port, as: Identity.sample("viewer"))
      var opened = 0
      while opened < LinkParameters.streams * 2, let stream = try? await viewer.openFileStream() {
        opened += 1
        // The shared Mac ends its direction as it ends the stream, which is when it grants the next.
        _ = try? await stream.next()
        await stream.end()
      }
      #expect(opened == LinkParameters.streams * 2)
    }

    @Test(
      "an address with no place left is turned away as a key not paired shows, while a paired key from it gets in",
      .timeLimit(.minutes(1))
    )
    func noPlace() async throws {
      let host = Identity.sample("host")
      let stranger = Identity.sample("stranger")
      let paired = Identity.sample("paired")
      let port = UInt16.random(in: 40_000...60_000)
      let (peers, arrived) = AsyncStream.makeStream(of: KeyHash.self)
      // A clock nobody moves: no place comes back, and no connection's time to open its lanes is up.
      let listening = Task {
        defer { arrived.finish() }
        try await LinkListener(
          identity: host,
          advert: nil,
          port: port,
          paired: { $0 == paired.keyHash },
          pace: DoorPace(room: 1),
          kept: KeptParts(most: .max, forGood: true),
          clock: ManualClock()
        )
        .run { link in
          arrived.yield(link.peer)
          await link.untilClosed()
        }
      }
      defer { listening.cancel() }
      var sessions = peers.makeAsyncIterator()
      // Never let in: the door's fill and one more from one address, so the one that waited longest is turned away and
      // takes the address's place.
      var waiting: [Link] = []
      for _ in 0..<Doorway.room + 1 {
        waiting.append(try await Self.dial("127.0.0.1", port: port, as: stranger))
        #expect(await sessions.next() == stranger.keyHash)
      }
      await waiting[0].untilClosed()
      // Its handshake finishes, and it is turned away as its first lane shows its key, before any session.
      let refused = try? await Self.dial("127.0.0.1", port: port, as: stranger, within: .seconds(2))
      await refused?.untilClosed()
      waiting.append(try await Self.dial("127.0.0.1", port: port, as: paired))
      #expect(await sessions.next() == paired.keyHash)
      waiting.append(try await Self.dial("::1", port: port, as: stranger))
      #expect(await sessions.next() == stranger.keyHash)
      withExtendedLifetime(waiting) {}
    }

    @Test(
      "where streams are kept, one no session reads is read to its end, or for a second while it goes on sending, then kept",
      .timeLimit(.minutes(1))
    )
    func unreadReadToEnd() async throws {
      let viewer = Identity.sample("viewer")
      let port = UInt16.random(in: 40_000...60_000)
      let kept = KeptParts(most: .max, forGood: true)
      let (peers, arrived) = AsyncStream.makeStream(of: KeyHash.self)
      let listening = Task {
        defer { arrived.finish() }
        try await Self.listener(as: Identity.sample("host"), on: port, keeping: kept)
          .run { link in arrived.yield(link.peer) }
      }
      defer { listening.cancel() }
      var sessions = peers.makeAsyncIterator()
      // Dialled first, so the listener is known to be up before the probe connects.
      let first = try await Self.dial("127.0.0.1", port: port, as: viewer)
      #expect(await sessions.next() == viewer.keyHash)
      let before = kept.count
      let probe = NetworkConnection<QUIC>(
        to: .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(integerLiteral: port)),
        using: LinkParameters.parameters(viewer) { _ in true }
      )
      let ended = try await probe.openStream()
      try await ended.send(Data([0xFF]) + Data(count: 8_000_000), endOfStream: true)
      // The probe's connection, and the stream.
      await eventually(turns: 50_000_000) { kept.count == before + 2 }
      // One that goes on sending is read for its second before it is kept, never sooner, however slow this Mac is.
      let clock = ContinuousClock()
      let start = clock.now
      let sending = try await probe.openStream()
      try await sending.send(Data([0xFF]) + Data(count: 100_000))
      await eventually(turns: 50_000_000) { kept.count == before + 3 }
      #expect(clock.now - start >= LinkListener.Taken.unreadLimit)
      withExtendedLifetime((first, probe, ended, sending)) {}
    }

    @Test(
      "past what it may keep the shared Mac takes no new connection, while the running session goes on to its end, and then stops",
      .timeLimit(.minutes(1))
    )
    func overfull() async throws {
      let port = UInt16.random(in: 40_000...60_000)
      // A connection and its three lanes fit; one stream more is past it.
      let kept = KeptParts(most: 4 * EndedConnections.part, forGood: true)
      let (links, arrived) = AsyncStream.makeStream(of: Link.self)
      let stopped = Ending()
      let listening = Task {
        defer { stopped.finish() }
        try await Self.listener(as: Identity.sample("host"), on: port, keeping: kept)
          .run { link in
            arrived.yield(link)
            _ = try? await link.control.receive()
          }
      }
      defer { listening.cancel() }
      let viewer = try await Self.dial("127.0.0.1", port: port, as: Identity.sample("viewer"))
      var arriving = links.makeAsyncIterator()
      let host = try #require(await arriving.next())
      // The session doesn't take it, so it is kept and weighed as it arrives.
      let side = try await viewer.openFileStream()
      await kept.filled.wait()
      let taken = kept.count
      _ = try? await Self.dial("127.0.0.1", port: port, as: Identity.sample("other"), within: .seconds(2))
      #expect(kept.count == taken)
      let notice = ControlMessage.notice(.locked)
      try await host.control.send(notice)
      #expect(try await viewer.control.receive() == notice)
      #expect(!stopped.hasEnded)
      try await viewer.control.send(.clockProbe(ClockProbe(id: 1, sent: 0)))
      await #expect(throws: LinkError.overfull) {
        try await listening.value
      }
      withExtendedLifetime(side) {}
    }

    @Test("the listener ends in closed once cancelled", .timeLimit(.minutes(1)))
    func cancelled() async throws {
      let port = UInt16.random(in: 40_000...60_000)
      let listening = Task {
        try await Self.listener(as: Identity.sample("host"), on: port)
          .run { _ in }
      }
      // Dialled first, so the listener is known to be up before it is cancelled.
      let link = try await Self.dial("127.0.0.1", port: port, as: Identity.sample("viewer"))
      listening.cancel()
      await #expect(throws: LinkError.closed) {
        try await listening.value
      }
      withExtendedLifetime(link) {}
    }

    // On the system's clock: a real connection's time is real. Keeping as below macOS 27 unless said.
    private static func listener(
      as host: Identity,
      on port: UInt16,
      keeping kept: KeptParts = KeptParts(most: .max, forGood: true)
    ) -> LinkListener {
      LinkListener(
        identity: host,
        advert: nil,
        port: port,
        paired: { _ in false },
        pace: DoorPace(),
        kept: kept,
        clock: ContinuousClock()
      )
    }

    private static func dial(
      _ address: String,
      port: UInt16,
      as viewer: Identity,
      within limit: Duration = .seconds(10)
    ) async throws -> Link {
      try await LinkDialer.dial(address, port: port, name: "host", identity: viewer, expecting: nil, within: limit)
    }
  }
#endif
