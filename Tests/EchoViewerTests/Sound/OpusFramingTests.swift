import Testing

@testable import EchoViewer

struct OpusFramingTests {
  @Test("a packet's first byte says how long its one frame is, and one of two frames or more is refused")
  func lengths() {
    // CELT at full band: 2.5, 5, 10 and 20 ms, one frame each.
    #expect(OpusFraming.frames(toc: 0b11100_000) == 120)
    #expect(OpusFraming.frames(toc: 0b11101_000) == 240)
    #expect(OpusFraming.frames(toc: 0b11110_000) == 480)
    #expect(OpusFraming.frames(toc: 0b11111_000) == 960)
    // SILK at 60 ms, and hybrid at 20 ms.
    #expect(OpusFraming.frames(toc: 0b00011_000) == 2_880)
    #expect(OpusFraming.frames(toc: 0b01101_000) == 960)
    // Two frames, two of a kind and any number: not one frame.
    for code in UInt8(1)...3 {
      #expect(OpusFraming.frames(toc: 0b11110_000 | code) == nil)
    }
  }
}
