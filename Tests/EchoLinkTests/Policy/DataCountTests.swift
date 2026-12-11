import Foundation
import Testing

@testable import EchoLink

struct DataCountTests {
  // A frame of 10,000 bytes sent, and four replies of 30 bytes received.
  private static let count = StreamCount(sentBytes: 10_000, sentMessages: 1, receivedBytes: 120, receivedMessages: 4)

  @Test("a link's bytes come to full packets and one more a message, each with its headers, and half as many acks back")
  func ipv4() {
    // 1,437 bytes a packet; 63 bytes of headers on each, 62 bytes an ack.
    let carried = DataCount(Self.count, over: .lan)
    #expect(carried == DataCount(sentBytes: 10_565, sentPackets: 9, receivedBytes: 558, receivedPackets: 7))
  }

  @Test("IPv6's headers are larger, so a packet holds less")
  func ipv6() {
    let carried = DataCount(Self.count, over: DataCount.Route(ipv6: true, tailnet: false))
    #expect(carried == DataCount(sentBytes: 10_828, sentPackets: 10, receivedBytes: 780, receivedPackets: 8))
  }

  @Test("inside Tailscale's tunnel a packet holds less still, and each carries the tunnel's own headers")
  func tailnet() {
    let carried = DataCount(Self.count, over: DataCount.Route(ipv6: false, tailnet: true))
    #expect(carried == DataCount(sentBytes: 11_351, sentPackets: 11, receivedBytes: 1_100, receivedPackets: 8))
  }

  @Test("a link that carried nothing counts nothing")
  func empty() {
    #expect(DataCount(StreamCount(), over: .lan) == .none)
  }

  @Test("the link's line counts what it carried each way with its estimated headers")
  func logLine() {
    let sent = ByteCountFormatter.string(fromByteCount: 10_565, countStyle: .decimal)
    let received = ByteCountFormatter.string(fromByteCount: 558, countStyle: .decimal)
    let line = "sent about \(sent) in 9 packets, received about \(received) in 7"
    #expect(DataCount(Self.count, over: .lan).logLine == line)
  }
}
