import EchoWire
import Foundation
import Testing

struct SoundPacketTests {
  private static let header = Data([1, 5, 0, 0, 0, 2, 0, 0, 0, 9, 0, 0, 0]) + Data(repeating: 0, count: 8)

  @Test("a sound packet with no Opus bytes, or a quiet mark with some, is refused")
  func kindMatchesBody() {
    #expect(throws: WireError.unknownValue) { try SoundPacket(datagram: Self.header) }
    var quiet = Self.header
    quiet[0] = 2
    #expect(throws: WireError.leftover(1)) { try SoundPacket(datagram: quiet + Data([7])) }
  }

  @Test("a datagram that ends inside its fields, of a kind not sound, or longer than the longest is refused")
  func strict() {
    #expect(throws: WireError.truncated) { try SoundPacket(datagram: Self.header.prefix(20)) }
    var other = Self.header
    other[0] = 3
    #expect(throws: WireError.unknownKind(3)) { try SoundPacket(datagram: other + Data([1])) }
    let long = Self.header + Data(count: SoundPacket.longestOpus + 1)
    #expect(throws: WireError.tooLong(SoundPacket.longest + 1)) { try SoundPacket(datagram: long) }
  }

  @Test("epoch or run 0, or more Opus than one datagram carries, can't be made")
  func cantBeMade() {
    #expect(SoundPacket(epoch: 0, run: 1, sequence: 0, firstSample: 0, opus: Data([1])) == nil)
    #expect(SoundPacket(epoch: 1, run: 0, sequence: 0, firstSample: 0, opus: Data([1])) == nil)
    #expect(
      SoundPacket(epoch: 1, run: 1, sequence: 0, firstSample: 0, opus: Data(count: SoundPacket.longestOpus + 1)) == nil
    )
    let largest = SoundPacket(epoch: 1, run: 1, sequence: 0, firstSample: 0, opus: Data(count: SoundPacket.longestOpus))
    #expect(largest?.datagram().count == SoundPacket.longest)
  }

  @Test("a profile chosen may cost less than the one asked for, never more")
  func cheaperProfiles() {
    #expect(SoundProfile.poorPath.costsNoMore(than: .tailnet))
    #expect(!SoundProfile.local.costsNoMore(than: .tailnet))
    #expect(SoundProfile.local.packetDuration == .milliseconds(10))
    #expect(SoundProfile.lowData.packetDuration == .milliseconds(20))
  }
}
