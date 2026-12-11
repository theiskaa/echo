#if DEBUG
  import EchoTestSupport
  import EchoWire
  import Foundation
  import Network
  import Testing

  @testable import EchoLink

  struct LinkListenerTests {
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
        try await LinkListener(identity: host, advert: nil, port: port)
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
      "the shared Mac keeps every connection it takes, so its last copy never goes inside Network's cleanup",
      .timeLimit(.minutes(1))
    )
    func keepsConnections() async throws {
      let host = Identity.sample("host")
      let viewer = Identity.sample("viewer")
      let port = UInt16.random(in: 40_000...60_000)
      let (peers, arrived) = AsyncStream.makeStream(of: KeyHash.self)
      let listening = Task {
        defer { arrived.finish() }
        try await LinkListener(identity: host, advert: nil, port: port)
          .run { link in arrived.yield(link.peer) }
      }
      defer { listening.cancel() }
      var sessions = peers.makeAsyncIterator()
      // Dialled first, so the listener is known to be up before the probes connect.
      let first = try await Self.dial("127.0.0.1", port: port, as: viewer)
      #expect(await sessions.next() == viewer.keyHash)
      let before = EndedConnections.count
      // Probes that connect and open a stream they never write to, so the shared Mac is given no stream it could
      // keep, then hang up: their lanes never come, as a probe let go just as it connected leaves it.
      for _ in 0..<3 {
        let probe = NetworkConnection<QUIC>(
          to: .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(integerLiteral: port)),
          using: LinkParameters.parameters(viewer) { _ in true }
        )
        _ = try await probe.openStream()
      }
      await eventually(turns: 50_000_000) { EndedConnections.count - before >= 3 }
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
        try await LinkListener(identity: Identity.sample("host"), advert: nil, port: port)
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

    private static func dial(_ address: String, port: UInt16, as viewer: Identity) async throws -> Link {
      try await LinkDialer.dial(
        address,
        port: port,
        name: "host",
        identity: viewer,
        expecting: nil,
        within: .seconds(10)
      )
    }
  }
#endif
