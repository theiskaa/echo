import EchoTestSupport
import Foundation
import Network
import Testing

@testable import EchoLink

struct LinkDialerTests {
  private let paired = KeyHash.sample("paired")
  private let other = KeyHash.sample("other")

  @Test("a dial that expects a key takes only that key; one that expects none, a probe or a first pairing, takes any")
  func pin() throws {
    #expect(LinkDialer.accepts(paired, expecting: paired))
    #expect(!LinkDialer.accepts(other, expecting: paired))
    #expect(LinkDialer.accepts(other, expecting: nil))
    let call = LinkDialer.Call(name: "work", identity: .sample("home"), expecting: paired)
    #expect(try LinkDialer.checked(paired, for: call) == paired)
    #expect(throws: LinkError.otherKey("work")) { try LinkDialer.checked(other, for: call) }
  }

  @Test("a tailnet address whose path shows no tunnel says Tailscale is off")
  func tailscaleOff() {
    #expect(LinkDialer.findsTailscaleOff(at: "100.101.102.103", over: []))
    #expect(LinkDialer.findsTailscaleOff(at: "100.64.0.1", over: [.wifi]))
    #expect(LinkDialer.findsTailscaleOff(at: "100.127.255.254", over: [.cellular]))
    #expect(LinkDialer.findsTailscaleOff(at: "fd7a:115c:a1e0::1234", over: [.wiredEthernet]))
    #expect(!LinkDialer.findsTailscaleOff(at: "100.101.102.103", over: [.other]))
    #expect(!LinkDialer.findsTailscaleOff(at: "fd7a:115c:a1e0::1234", over: [.wifi, .other]))
  }

  @Test("an IPv4 address written as IPv6 is judged as the IPv4 one, and the 4via6 range as the tailnet's own")
  func mappedAddress() {
    #expect(LinkDialer.findsTailscaleOff(at: "::ffff:100.101.102.103", over: []))
    #expect(!LinkDialer.findsTailscaleOff(at: "::ffff:100.101.102.103", over: [.other]))
    #expect(!LinkDialer.findsTailscaleOff(at: "::ffff:192.168.1.20", over: []))
    #expect(LinkDialer.findsTailscaleOff(at: "fd7a:115c:a1e0:b1a::1", over: [.wifi]))
  }

  @Test("an address on this network is never judged by the tunnel")
  func otherAddress() {
    let addresses: [NWEndpoint.Host] = [
      "192.168.1.20", "100.63.255.255", "100.128.0.1", "10.100.64.1", "fe80::1", "fd7a:115c:a1e1::1234",
    ]
    for address in addresses {
      #expect(!LinkDialer.findsTailscaleOff(at: address, over: []))
      #expect(!LinkDialer.findsTailscaleOff(at: address, over: [.wifi]))
    }
  }

  @Test("a MagicDNS name whose path shows Wi-Fi is never judged by the tunnel")
  func name() {
    #expect(!LinkDialer.findsTailscaleOff(at: "work.example.ts.net", over: [.wifi]))
    #expect(!LinkDialer.findsTailscaleOff(at: "work.local", over: []))
  }

  @Test("a dial of four seconds or more that nobody answered by half its time is tried once more, in what is left")
  func triedAgain() async throws {
    let limits = Recorder<Duration>()
    let answer = try await LinkDialer.trying(within: .seconds(5)) { (limit: Duration) async throws(LinkError) in
      limits.record(limit)
      guard limits.all.count > 1 else {
        throw .unreachable("work")
      }
      return "answered"
    }
    #expect(answer == "answered")
    #expect(limits.all == [.milliseconds(2500), .milliseconds(2500)])
  }

  @Test("Tailscale found off is tried once more too, as it may still be coming up, and the second answer stands")
  func tailscaleComingUp() async {
    let tries = Recorder<Duration>()
    await #expect(throws: LinkError.unreachable("work")) {
      try await LinkDialer.trying(within: .seconds(4)) { (limit: Duration) async throws(LinkError) -> String in
        tries.record(limit)
        throw tries.all.count > 1 ? .unreachable("work") : .tailscaleOff("work")
      }
    }
    #expect(tries.all.count == 2)
  }

  @Test("a dial under four seconds, as a probe's, is tried once, for all its time")
  func triedOnce() async {
    let limits = Recorder<Duration>()
    await #expect(throws: LinkError.unreachable("work")) {
      try await LinkDialer.trying(within: .seconds(2)) { (limit: Duration) async throws(LinkError) -> String in
        limits.record(limit)
        throw .unreachable("work")
      }
    }
    #expect(limits.all == [.seconds(2)])
  }

  @Test("a Mac that answered, with another key or by ending the connection, isn't tried again")
  func answered() async {
    for answer in [LinkError.otherKey("work"), .closed] {
      let tries = Recorder<Duration>()
      await #expect(throws: answer) {
        try await LinkDialer.trying(within: .seconds(5)) { (limit: Duration) async throws(LinkError) -> String in
          tries.record(limit)
          throw answer
        }
      }
      #expect(tries.all.count == 1)
    }
  }
}
