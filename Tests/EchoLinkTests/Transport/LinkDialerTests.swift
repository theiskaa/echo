import CryptoKit
import Foundation
import Network
import Testing

@testable import EchoLink

struct LinkDialerTests {
  private let paired = KeyHash(bytes: Data(SHA256.hash(data: Data("paired".utf8))))
  private let other = KeyHash(bytes: Data(SHA256.hash(data: Data("other".utf8))))

  @Test("a dial that expects a key takes only that key; one that expects none, a probe or a first pairing, takes any")
  func pin() {
    #expect(LinkDialer.accepts(paired, expecting: paired))
    #expect(!LinkDialer.accepts(other, expecting: paired))
    #expect(LinkDialer.accepts(other, expecting: nil))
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
}
