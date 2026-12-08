#if DEBUG
  import EchoTestSupport
  import Foundation
  import Network
  import Security
  import Testing

  @testable import EchoLink

  struct ListenerReleaseTests {
    @Test(
      "the shared Mac keeps every connection it takes, so its last copy never goes inside Network's cleanup",
      .timeLimit(.minutes(1))
    )
    func keepsConnections() async throws {
      let host = try Self.identity("host")
      let viewer = try Self.identity("viewer")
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
      let first = try await LinkDialer.dial(
        "127.0.0.1",
        port: port,
        name: "host",
        identity: viewer,
        expecting: nil,
        within: .seconds(10)
      )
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

    private static func identity(_ name: String) throws -> Identity {
      let attributes: [CFString: Any] = [kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeySizeInBits: 256]
      let key = try #require(SecKeyCreateRandomKey(attributes as CFDictionary, nil))
      return try #require(Identity(privateKey: key, name: name, counter: .unsaved()))
    }
  }
#endif
