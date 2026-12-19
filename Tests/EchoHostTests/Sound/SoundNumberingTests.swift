import EchoWire
import Foundation
import Testing

@testable import EchoHost

struct SoundNumberingTests {
  @Test("packets count on within a run, a silence ends it at the next number, and the next sound starts a new run at 0")
  func runs() throws {
    var numbering = SoundNumbering(epoch: 4)
    let chunks: [SoundChunk] = [.sound([1], at: 0), .sound([2], at: 10), .quiet(at: 20), .sound([3], at: 90)]
    let packets = try chunks.compactMap { chunk in
      try numbering.datagram(for: chunk)
        .map { try SoundPacket(datagram: $0) }
    }
    #expect(packets.map { [$0.run, $0.sequence] } == [[1, 0], [1, 1], [1, 2], [2, 0]])
    #expect(packets.map(\.epoch) == [4, 4, 4, 4])
    #expect(packets[2].opus.isEmpty)
  }

  @Test("a packet longer than one datagram carries is dropped, leaving its number unused")
  func tooLong() throws {
    var numbering = SoundNumbering(epoch: 1)
    let long = [UInt8](repeating: 7, count: SoundPacket.longestOpus + 1)
    let dropped = numbering.datagram(for: .sound(long, at: 0))
    #expect(dropped == nil)
    let made = numbering.datagram(for: .sound([1], at: 20))
    let next = try #require(made)
    #expect(try SoundPacket(datagram: next).sequence == 1)
  }
}
