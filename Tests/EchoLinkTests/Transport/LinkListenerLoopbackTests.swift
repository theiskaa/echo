#if DEBUG
  import Darwin
  import EchoTestClock
  import EchoTestSupport
  import EchoWire
  import Foundation
  import Network
  import Synchronization
  import Testing

  @testable import EchoLink

  /// The listener against real connections over this Mac's loopback: what only Network can show.
  @Suite(.enabled(if: Loopback.isAsked))
  struct LinkListenerLoopbackTests {
    @Test(
      "a stream that ends before its lane byte, as a viewer that hangs up at once leaves, can't stop its Mac's lanes",
      .timeLimit(.minutes(1))
    )
    func emptyStream() async throws {
      try await Self.withProbes { makeProbe, expectSession in
        let probe = makeProbe()
        let empty = try await probe.openStream()
        try await empty.send(Data(), endOfStream: true)
        // The probe's own lanes come after its empty stream, so its session shows the empty one was read first.
        var lanes = [empty]
        for lane in [Lane.control, .input, .video] {
          let stream = try await probe.openStream()
          try await stream.send(Data([lane.rawValue]))
          lanes.append(stream)
        }
        await expectSession()
        withExtendedLifetime((probe, lanes)) {}
      }
    }

    @Test(
      "below macOS 27 the shared Mac keeps every connection it takes, so its last copy never goes inside Network's cleanup",
      .timeLimit(.minutes(1))
    )
    func keepsConnections() async throws {
      let kept = Self.keeping()
      try await Self.withProbes(keeping: kept) { makeProbe, _ in
        let before = kept.count
        // Probes that connect, open a stream they never write to and hang up. The shared Mac may be told of that stream
        // as it goes, and keeps it too then.
        for _ in 0..<3 {
          let probe = makeProbe()
          _ = try await probe.openStream()
        }
        await eventually(turns: 50_000_000) { kept.count - before >= 3 }
      }
    }

    @Test(
      "both Macs count alike what a link carried each way, its lane bytes, side streams and their ends in, on its route",
      .timeLimit(.minutes(1))
    )
    func countedAlike() async throws {
      try await Self.withLinks("::1") { viewer, host in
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
    }

    @Test(
      "where streams are kept, a Mac never let in opens only the streams a connection starts with, as none is let go",
      .timeLimit(.minutes(1))
    )
    func neverLetIn() async throws {
      let kept = Self.keeping()
      // A session that never takes the file lane's streams, as a Mac waiting at the door has none that does.
      try await Self.withLinks(keeping: kept) { viewer, host in
        let before = kept.count
        // Twice what it may open, all at once, each ended as it opens: those past what a connection starts with wait
        // for a grant that never comes. The shared Mac keeps each it is given, so it counts them.
        await withTaskGroup(of: Void.self) { group in
          for _ in 0..<LinkParameters.streams * 2 {
            group.addTask {
              if let stream = try? await viewer.openFileStream() {
                await stream.end()
              }
            }
          }
        }
        let allowed = LinkParameters.streams - Lane.session.count
        // Over loopback Network itself now and then ends a connection whose streams churn like this, before all it may
        // open have reached this Mac; that run shows only that no more arrived than it may open.
        await eventually(turns: 50_000_000) { kept.count - before >= allowed || viewer.hasEnded }
        #expect(kept.count - before >= 1)
        #expect(kept.count - before <= allowed)
        #expect(viewer.hasEnded || kept.count - before == allowed)
        viewer.discard()
        withExtendedLifetime(host) {}
      }
    }

    @Test(
      "a Mac that was let in goes on opening a stream for each transfer, past those a connection starts with, whether either Mac keeps them or lets them go",
      .timeLimit(.minutes(1)),
      arguments: Self.rules,
      Self.rules
    )
    func letIn(forGood: Bool, viewerKeeps: Bool) async throws {
      let port = Loopback.port()
      let listening = Task {
        try await Self.listener(as: Identity.sample("host"), on: port, keeping: Self.kept(forGood))
          .run { link in
            for await stream in link.fileStreams() {
              await stream.end()
            }
          }
      }
      defer { listening.cancel() }
      let viewer = try await Self.dial(
        "127.0.0.1",
        port: port,
        as: Identity.sample("viewer"),
        keeping: Self.kept(viewerKeeps)
      )
      var opened = 0
      while opened < LinkParameters.streams * 2, let stream = try? await viewer.openFileStream() {
        opened += 1
        // The shared Mac ends its direction as it ends the stream, which is when it grants the next; where it lets the
        // stream go, that resets it, and only the stream.
        do {
          let reply = try await stream.next()
          #expect(reply == nil)
        } catch {
          #expect(!forGood)
        }
        await stream.end()
      }
      #expect(opened == LinkParameters.streams * 2)
      #expect(!viewer.hasEnded)
    }

    @Test(
      "an address with no place left is turned away as a key not paired shows, while a paired key from it gets in",
      .timeLimit(.minutes(1))
    )
    func noPlace() async throws {
      let host = Identity.sample("host")
      let stranger = Identity.sample("stranger")
      let paired = Identity.sample("paired")
      let port = Loopback.port()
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
          kept: Self.keeping(),
          clock: ManualClock()
        )
        .run { link in
          arrived.yield(link.peer)
          await link.untilClosed()
        }
      }
      defer { listening.cancel() }
      var sessions = peers.makeAsyncIterator()
      // Never let in: it takes the address's one place as it starts to wait.
      var waiting = [try await Self.dial("127.0.0.1", port: port, as: stranger)]
      #expect(await sessions.next() == stranger.keyHash)
      // The next from that address has none left: its handshake finishes, and it is turned away as its first lane shows
      // its key, before any session.
      let refused = try? await Self.dial("127.0.0.1", port: port, as: stranger, within: .seconds(2))
      await refused?.untilClosed()
      refused?.discard()
      waiting.append(try await Self.dial("127.0.0.1", port: port, as: paired))
      #expect(await sessions.next() == paired.keyHash)
      waiting.append(try await Self.dial("::1", port: port, as: stranger))
      #expect(await sessions.next() == stranger.keyHash)
      for link in waiting {
        link.discard()
      }
    }

    @Test(
      "a connection shows the other Mac's key while it is up and none once it is gone, stopping nothing",
      .timeLimit(.minutes(1))
    )
    func keyWhileUp() async throws {
      let port = Loopback.port()
      let viewer = Identity.sample("viewer")
      let kept = Self.keeping()
      let listener = try NetworkListener(
        using: LinkParameters.parameters(Identity.sample("host")) { _ in true }
          .localPort(NWEndpoint.Port(integerLiteral: port))
      )
      let (connections, taken) = AsyncStream.makeStream(of: NetworkConnection<QUIC>.self)
      // Unstructured: the listener runs beside the viewer until the test stops it.
      let listening = Task {
        try await listener.run { connection in
          kept.keep(connection)
          try? await connection.inboundStreams { stream in
            kept.keep(stream)
            taken.yield(connection)
          }
        }
      }
      defer { listening.cancel() }
      let dialled = try await Self.dial("127.0.0.1", port: port, as: viewer)
      var arriving = connections.makeAsyncIterator()
      let connection = try #require(await arriving.next())
      #expect(LinkParameters.peer(of: connection) == viewer.keyHash)
      // Stopped, the listener cancels the connection, as Echo cancels one it turns away, and Network drops its QUIC;
      // one the viewer hung up on kept it (macOS 27.0.1, loopback).
      listening.cancel()
      await dialled.untilClosed()
      #expect(LinkParameters.peer(of: connection) == nil)
      dialled.discard()
    }

    @Test(
      "where streams are kept, one no session reads is weighed as it arrives and read to its end, or while its second isn't up",
      .timeLimit(.minutes(1))
    )
    func unreadReadToEnd() async throws {
      let kept = Self.keeping()
      let clock = ManualClock()
      try await Self.withProbes(keeping: kept, clock: clock) { makeProbe, _ in
        let before = kept.count
        let probe = makeProbe()
        let ended = try await probe.openStream()
        try await ended.send(Data([0xFF]) + Data(count: 8_000_000), endOfStream: true)
        // The probe's connection, and the stream.
        await eventually(turns: 50_000_000) { kept.count == before + 2 }
        // One that goes on sending is weighed as it arrives, and read for as long as its second isn't up: far more than
        // the stream's window gets through.
        let sending = try await probe.openStream()
        try await sending.send(Data([0xFF]) + Data(count: 16_000_000))
        #expect(kept.count == before + 3)
        withExtendedLifetime((probe, ended, sending)) {}
      }
    }

    @Test(
      "where streams are kept, one still sending when its reader gave up is read on to its end, and weighed only while it is",
      .timeLimit(.minutes(1))
    )
    func givenUpReadToEnd() async throws {
      let kept = Self.keeping()
      let clock = ManualClock()
      try await Self.withProbes(keeping: kept, clock: clock) { makeProbe, _ in
        let before = kept.bytes
        let probe = makeProbe()
        let sending = try await probe.openStream()
        try await sending.send(Data([0xFF]) + Data(count: 1_000))
        // The connection and the stream kept, then the stream read for its second, which ends as the clock moves.
        let weighed = before + EndedConnections.connection + EndedConnections.unread
        await eventually(turns: 50_000_000) { kept.bytes == weighed }
        let second = clock.now.advanced(by: LinkListener.Taken.unreadLimit)
        await eventually(turns: 50_000_000) { clock.sleeps(until: second) }
        clock.advance(by: LinkListener.Taken.unreadLimit)
        await eventually(turns: 50_000_000) { kept.bytes == weighed + EndedConnections.draining }
        try await sending.send(Data(count: 200_000), endOfStream: true)
        await eventually(turns: 50_000_000) { kept.bytes == weighed }
        withExtendedLifetime((probe, sending)) {}
      }
    }

    @Test(
      "past what it may keep the shared Mac takes no new connection, while the running session goes on to its end, and then stops",
      .timeLimit(.minutes(1))
    )
    func overfull() async throws {
      let port = Loopback.port()
      // A connection and its three lanes fit; one stream more is past it.
      let kept = Self.keeping(most: EndedConnections.connection + 3 * EndedConnections.lane)
      let (links, arrived) = AsyncStream.makeStream(of: Link.self)
      let stopped = Ending()
      let listener = Self.listener(as: Identity.sample("host"), on: port, keeping: kept)
      let listening = Task {
        defer { stopped.finish() }
        try await listener.run { link in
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
      await listener.tookLast.wait()
      let taken = kept.count
      // A new connection's handshake never finishes, as the listener takes no connection more (seen over loopback;
      // Network promises only that it hands none over): one asked to open a stream is never ready at any moment while
      // a dial beside it gives up after two seconds, unreachable.
      let probe = NetworkConnection<QUIC>(
        to: .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(integerLiteral: port)),
        using: LinkParameters.parameters(Identity.sample("other")) { _ in true }
      )
      let wasReady = Atomic(false)
      _ = probe.onStateUpdate { _, state in
        if state == .ready {
          wasReady.store(true, ordering: .relaxed)
        }
      }
      // Unstructured: the probe's handshake goes on beside the dial, and is cancelled below once it is checked.
      let opening = Task { try? await probe.openStream() }
      await #expect(throws: LinkError.unreachable("host")) {
        try await Self.dial("127.0.0.1", port: port, as: Identity.sample("other"), within: .seconds(2))
      }
      let everReady = wasReady.load(ordering: .relaxed)
      #expect(!everReady)
      #expect(probe.state != .ready)
      opening.cancel()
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

    @Test(
      "where streams are kept, one that arrives once the shared Mac keeps too much is kept unread, never handed to the running session",
      .timeLimit(.minutes(1))
    )
    func noneTakenOnceFull() async throws {
      let port = Loopback.port()
      let kept = Self.keeping(most: Self.room)
      let (links, arrived) = AsyncStream.makeStream(of: Link.self)
      let handed = Recorder<Int>()
      let listening = Task {
        try await Self.listener(as: Identity.sample("host"), on: port, keeping: kept)
          .run { link in
            arrived.yield(link)
            for await stream in link.fileStreams() {
              handed.record(1)
              await stream.end()
            }
          }
      }
      defer { listening.cancel() }
      let viewer = try await Self.dial("127.0.0.1", port: port, as: Identity.sample("viewer"))
      var arriving = links.makeAsyncIterator()
      let host = try #require(await arriving.next())
      let first = try await viewer.openFileStream()
      try await first.send(.done)
      await eventually(turns: 50_000_000) { handed.all.count == 1 }
      // Past what it may keep, as a crowd of earlier connections would leave it.
      kept.keep(0, weighing: Self.room)
      let before = kept.count
      let late = try await viewer.openFileStream()
      try await late.send(.done)
      await eventually(turns: 50_000_000) { kept.count == before + 1 }
      await settle()
      #expect(handed.all.count == 1)
      withExtendedLifetime((host, first, late)) {}
    }

    @Test(
      "a visit whose session the shared Mac ended is let go there, so the viewer sees its connection close",
      .timeLimit(.minutes(1)),
      arguments: Self.rules
    )
    func visitLetGo(forGood: Bool) async throws {
      let port = Loopback.port()
      let listening = Task {
        try await Self.listener(as: Identity.sample("host"), on: port, keeping: Self.kept(forGood))
          .run { _ in }
      }
      defer { listening.cancel() }
      for _ in 0..<3 {
        let viewer = try await Self.dial("127.0.0.1", port: port, as: Identity.sample("viewer"))
        await viewer.untilClosed()
        // Ended as a viewer does, whichever Mac ended the session.
        viewer.discard()
      }
    }

    @Test(
      "where nothing is kept, a hundred finished visits leave nothing behind once Network's own caches lapse",
      .enabled(if: !EndedConnections.forGood, "letting go of what Network hands over traps below macOS 27"),
      .timeLimit(.minutes(3))
    )
    func visitsLeaveNothing() async throws {
      let port = Loopback.port()
      let sessions = Atomic(0)
      // Paired, so no visit waits at the door or is paced there.
      let listening = Task {
        try await Self.listener(as: Identity.sample("host"), on: port, keeping: Self.kept(false), pairing: true)
          .run { _ in sessions.add(1, ordering: .relaxed) }
      }
      defer { listening.cancel() }
      let viewer = Identity.sample("viewer")
      // Warmed up first, so what Network and the test keep once is in both counts.
      for _ in 0..<20 {
        try await Self.visit(port, as: viewer)
      }
      var hundreds = 0
      var disturbed = true
      // What a test beside this one keeps for good is in the count too, up to 309 parts seen, so one that met any is
      // made again.
      while disturbed {
        let others = Self.partsHeld()
        let before = Self.inUse()
        for _ in 0..<100 {
          try await Self.visit(port, as: viewer)
        }
        hundreds += 1
        // Network keeps each connection's path and parameters, about 10 KB a visit, for some 30 s after it ends (macOS
        // 27, loopback), so the count is read until that has lapsed; a visit Echo held on to costs far more, for good.
        await eventually(turns: 100_000_000) { Self.inUse() - before < 100_000 || Self.partsHeld() != others }
        disturbed = Self.partsHeld() != others
      }
      #expect(sessions.load(ordering: .relaxed) == 20 + 100 * hundreds)
    }

    @Test(
      "a storm of connections hung up as they connect, as their streams arrive or as their lanes open, as a viewer's standby dials over a failing network leave, never stops the shared Mac taking sessions",
      .timeLimit(.minutes(3)),
      arguments: Self.rules
    )
    func storm(forGood: Bool) async throws {
      let port = Loopback.port()
      let (peers, arrived) = AsyncStream.makeStream(of: KeyHash.self)
      // Paired, so no connection waits at the door, and each that opens its lanes has a session that ends with it.
      let listening = Task {
        defer { arrived.finish() }
        try await Self.listener(as: Identity.sample("host"), on: port, keeping: Self.kept(forGood), pairing: true)
          .run { link in
            arrived.yield(link.peer)
            await link.untilClosed()
          }
      }
      defer { listening.cancel() }
      var sessions = peers.makeAsyncIterator()
      let viewer = Identity.sample("viewer")
      // Dialled first, so the listener is known to be up before the storm.
      let first = try await Self.dial("127.0.0.1", port: port, as: viewer)
      #expect(await sessions.next() == viewer.keyHash)
      for _ in 0..<Self.stormRounds {
        await withTaskGroup(of: Void.self) { group in
          for stage in 0..<Self.stormWidth {
            group.addTask {
              await Self.hangUp(port, as: viewer, after: stage % 6)
            }
          }
        }
      }
      let last = Identity.sample("last")
      let after = try await Self.dial("127.0.0.1", port: port, as: last)
      var lastIn = false
      while !lastIn, let peer = await sessions.next() {
        lastIn = peer == last.keyHash
      }
      #expect(lastIn)
      after.discard()
      first.discard()
    }

    // Connections a storm makes at once, and how many times.
    private static let stormWidth = 12
    private static let stormRounds = 25

    // A connection let go at one of six stages: before its handshake ends, once it opened a stream that carries
    // nothing, once one carries an unknown lane's byte, or once one, two or all three of its lanes are open.
    private static func hangUp(_ port: UInt16, as viewer: Identity, after stage: Int) async {
      let connection = NetworkConnection<QUIC>(
        to: .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(integerLiteral: port)),
        using: LinkParameters.parameters(viewer) { _ in true }
      )
      guard stage > 0 else {
        // Unstructured: the handshake starts, and the connection is let go while it runs.
        let opening = Task { try? await connection.openStream() }
        await Task.yield()
        opening.cancel()
        return
      }
      let bytes: [Data] =
        switch stage {
        case 1: [Data()]
        case 2: [Data([0xFF])]
        default:
          [Lane.control, .input, .video]
            .prefix(stage - 2)
            .map { Data([$0.rawValue]) }
        }
      var streams: [QUIC.Stream<QUICStream>] = []
      for byte in bytes {
        guard let stream = try? await connection.openStream(), (try? await stream.send(byte)) != nil else {
          break
        }
        streams.append(stream)
      }
      withExtendedLifetime((connection, streams)) {}
    }

    @Test("the listener ends in closed once cancelled", .timeLimit(.minutes(1)))
    func cancelled() async throws {
      let port = Loopback.port()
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

    // Keeping, then letting go too where this Mac's own rule does: letting go of what Network hands over traps below
    // macOS 27, so it isn't tried there.
    static let rules = EndedConnections.forGood ? [true] : [true, false]
    // A real connection's time is real, so what waits on one is bounded on the system's clock.
    static let clock = ContinuousClock()
    // What keeps for good is never let go itself, as a test's own would be as it ends, letting go of all it kept.
    private static let held = Mutex<[KeptParts]>([])
    // Room for a few connections' parts.
    private static let room = 100 * EndedConnections.unread

    @Test(
      "the shared Mac's datagrams reach a viewer that opened its channel first, each as it was sent, beside the lanes",
      .timeLimit(.minutes(1))
    )
    func datagramsArrive() async throws {
      try await Self.withLinks { dialled, shared in
        #expect(await dialled.datagrams.open())
        let sent = Mutex(0)
        let heard = Mutex<Set<UInt8>>([])
        let pause: @Sendable (Duration) async throws -> Void = { try await Self.clock.sleep(for: $0) }
        _ = try? await withDeadline(.seconds(5), failure: LinkError.closed, cancelled: .closed, pause: pause) {
          () async throws(LinkError) -> Void in
          for index in 0..<20 {
            try await shared.datagrams.send(Data(repeating: UInt8(index), count: 200))
            sent.withLock { $0 += 1 }
          }
          while heard.withLock({ $0.count }) < 15 {
            let datagram = try await dialled.datagrams.receive()
            heard.withLock { _ = $0.insert(datagram[datagram.startIndex]) }
          }
        }
        #expect(sent.withLock { $0 } == 20)
        #expect(heard.withLock { $0.count } >= 15)
        withExtendedLifetime(dialled) {}
      }
    }

    @Test("a datagram sent once the other Mac hung up fails as closed, stopping nothing", .timeLimit(.minutes(1)))
    func datagramOnceGone() async throws {
      let port = Loopback.port()
      let opened = Ending()
      let (outcomes, sent) = AsyncStream.makeStream(of: LinkError?.self)
      // Unstructured: the listener runs beside the viewer and is cancelled as the test ends.
      let listening = Task {
        defer { sent.finish() }
        try await Self.listener(as: Identity.sample("host"), on: port)
          .run { link in
            _ = await link.datagrams.open()
            opened.finish()
            await link.untilClosed()
            do throws(LinkError) {
              try await link.datagrams.send(Data(count: 200))
              sent.yield(nil)
            } catch {
              sent.yield(error)
            }
          }
      }
      defer { listening.cancel() }
      do {
        let viewer = try await Self.dial("127.0.0.1", port: port, as: Identity.sample("viewer"))
        await opened.wait()
        withExtendedLifetime(viewer) {}
      }
      var ended = outcomes.makeAsyncIterator()
      #expect(await ended.next() == .some(.closed))
    }

    private static func withProbes(
      keeping kept: KeptParts = Self.keeping(),
      clock: (any Clock<Duration>)? = nil,
      _ test: (() -> NetworkConnection<QUIC>, () async -> Void) async throws -> Void
    ) async throws {
      let host = Identity.sample("host")
      let viewer = Identity.sample("viewer")
      let port = Loopback.port()
      let (peers, arrived) = AsyncStream.makeStream(of: KeyHash.self)
      // Unstructured: the listener runs beside the probes and is cancelled when the test ends.
      let listening = Task {
        defer { arrived.finish() }
        // The listener's own clock, the system's, unless the test gives one.
        let door =
          if let clock {
            listener(as: host, on: port, keeping: kept, clock: clock)
          } else {
            listener(as: host, on: port, keeping: kept)
          }
        try await door.run { link in arrived.yield(link.peer) }
      }
      defer { listening.cancel() }
      var sessions = peers.makeAsyncIterator()
      func expectSession() async {
        #expect(await sessions.next(isolation: #isolation) == viewer.keyHash)
      }
      func probe() -> NetworkConnection<QUIC> {
        NetworkConnection<QUIC>(
          to: .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(integerLiteral: port)),
          using: LinkParameters.parameters(viewer) { _ in true }
        )
      }
      // Dial first so the listener is known to be up before the probes connect.
      let first = try await dial("127.0.0.1", port: port, as: viewer)
      await expectSession()
      try await test(probe, expectSession)
      withExtendedLifetime(first) {}
    }

    private static func withLinks(
      _ address: String = "127.0.0.1",
      keeping kept: KeptParts = Self.keeping(),
      _ test: (Link, Link) async throws -> Void
    ) async throws {
      let port = Loopback.port()
      let (links, arrived) = AsyncStream.makeStream(of: Link.self)
      // Unstructured: the listener holds the link open until the test cancels it.
      let listening = Task {
        defer { arrived.finish() }
        try await listener(as: Identity.sample("host"), on: port, keeping: kept)
          .run { link in
            arrived.yield(link)
            await link.untilClosed()
          }
      }
      defer { listening.cancel() }
      let viewer = try await dial(address, port: port, as: Identity.sample("viewer"))
      var arriving = links.makeAsyncIterator()
      let host = try #require(await arriving.next())
      try await test(viewer, host)
    }

    private static func keeping(most: Int = .max) -> KeptParts {
      let kept = KeptParts(most: most, forGood: true)
      held.withLock { $0.append(kept) }
      return kept
    }

    static func kept(_ forGood: Bool) -> KeptParts {
      forGood ? keeping() : KeptParts(most: .max, forGood: false)
    }

    // On the system's clock and keeping as below macOS 27, unless said.
    static func listener(
      as host: Identity,
      on port: UInt16,
      keeping kept: KeptParts = Self.keeping(),
      pairing paired: Bool = false,
      clock: some Clock<Duration> = Self.clock
    ) -> LinkListener {
      LinkListener(
        identity: host,
        advert: nil,
        port: port,
        paired: { _ in paired },
        pace: DoorPace(),
        kept: kept,
        clock: clock
      )
    }

    // A visit the shared Mac ends at once, over once the viewer sees it close.
    private static func visit(_ port: UInt16, as viewer: Identity) async throws {
      let link = try await dial("127.0.0.1", port: port, as: viewer)
      await link.untilClosed()
      link.discard()
    }

    // How many parts the tests here keep for good now.
    private static func partsHeld() -> Int {
      held.withLock { held in
        held.map(\.count)
          .reduce(0, +)
      }
    }

    // The bytes malloc has handed out and not had back, in every zone.
    private static func inUse() -> Int {
      var statistics = malloc_statistics_t()
      malloc_zone_statistics(nil, &statistics)
      return statistics.size_in_use
    }

    static func dial(
      _ address: String,
      port: UInt16,
      as viewer: Identity,
      within limit: Duration = .seconds(10),
      keeping kept: KeptParts = EndedConnections.kept
    ) async throws -> Link {
      let call = LinkDialer.Call(name: "host", identity: viewer, expecting: nil)
      return try await LinkDialer.dial(address, port: port, call, within: limit, clock: clock, keptBy: kept)
    }
  }
#endif
