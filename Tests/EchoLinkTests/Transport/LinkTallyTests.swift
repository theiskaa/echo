import EchoTestSupport
import EchoWire
import Network
import Testing

@testable import EchoLink

struct LinkTallyTests {
  @Test("a link's route is told by the other Mac's address: IPv6 or not, and inside Tailscale's ranges or not")
  func route() {
    let port = NWEndpoint.Port(integerLiteral: 7678)
    let routes = ["192.168.1.20", "fe80::1", "100.101.102.103", "fd7a:115c:a1e0::1", "::ffff:100.101.102.103"]
      .map { DataCount.Route(.hostPort(host: NWEndpoint.Host($0), port: port)) }
    #expect(
      routes == [
        .lan, DataCount.Route(ipv6: true, tailnet: false), DataCount.Route(ipv6: false, tailnet: true),
        DataCount.Route(ipv6: true, tailnet: true), DataCount.Route(ipv6: false, tailnet: true),
      ]
    )
    #expect(DataCount.Route(nil) == .lan)
  }

  #if DEBUG
    @Test(
      "both Macs count alike what a link carried each way, its lane bytes, side streams and their ends in",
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
      let viewer = try await LinkDialer.dial(
        "127.0.0.1",
        port: port,
        name: "host",
        identity: Identity.sample("viewer"),
        expecting: nil,
        within: .seconds(10)
      )
      var arriving = links.makeAsyncIterator()
      let host = try #require(await arriving.next())
      var sides = host.fileStreams()
        .makeAsyncIterator()
      try await viewer.control.send(.clockProbe(ClockProbe(id: 1, sent: 0)))
      _ = try await host.control.receive()
      try await host.control.send(.notice(.locked))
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
      let (sent, heard) = (viewer.tally.carried, host.tally.carried)
      #expect(sent.sentPackets > 0)
      #expect(sent.sentBytes == heard.receivedBytes)
      #expect(sent.sentPackets == heard.receivedPackets)
      #expect(sent.receivedBytes == heard.sentBytes)
      #expect(sent.receivedPackets == heard.sentPackets)
    }
  #endif
}
