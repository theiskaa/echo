import Foundation
import Testing

@testable import EchoViewer

struct OpusFramingTests {
  @Test("a packet of one frame lasts as long as its first byte says")
  func oneFrame() {
    // CELT at full band: 2.5, 5, 10 and 20 ms.
    #expect(OpusFraming.samples(in: Data([0b11100_000])) == 120)
    #expect(OpusFraming.samples(in: Data([0b11101_000])) == 240)
    #expect(OpusFraming.samples(in: Data([0b11110_000])) == 480)
    #expect(OpusFraming.samples(in: Data([0b11111_000])) == 960)
    // SILK at 60 ms, and hybrid at 20 ms.
    #expect(OpusFraming.samples(in: Data([0b00011_000])) == 2_880)
    #expect(OpusFraming.samples(in: Data([0b01101_000])) == 960)
  }

  @Test("a packet of several frames lasts all of them, a count byte saying how many past two")
  func severalFrames() {
    // Two 5 ms frames, equal or not, last 10 ms; so does one 10 ms frame said with a count.
    #expect(OpusFraming.samples(in: Data([0b11101_001])) == 480)
    #expect(OpusFraming.samples(in: Data([0b11101_010, 1])) == 480)
    #expect(OpusFraming.samples(in: Data([0b11110_011, 1])) == 480)
    #expect(OpusFraming.samples(in: Data([0b11101_011, 4])) == 960)
  }

  @Test("a packet of no frames, one with no count, and one longer than a packet may last are refused")
  func refused() {
    #expect(OpusFraming.samples(in: Data()) == nil)
    #expect(OpusFraming.samples(in: Data([0b11110_011])) == nil)
    #expect(OpusFraming.samples(in: Data([0b11110_011, 0])) == nil)
    #expect(OpusFraming.samples(in: Data([0b11111_011, 7])) == nil)
  }
}
