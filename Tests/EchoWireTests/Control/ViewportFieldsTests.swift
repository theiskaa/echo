import EchoWire
import Foundation
import Testing

/// A stream started says the generation, then the very fields of the viewport it answers, in the same order.
struct ViewportFieldsTests {
  // A body as the reader sees it: the message's bytes past its header.
  private static func body(_ message: ControlMessage) -> Data {
    let bytes = message.encoded()
    return Data(bytes.dropFirst(Framing.headerSize))
  }

  @Test("a stream started is its generation followed by a viewport's bytes, with a part shown or the whole display")
  func sharedFields() throws {
    let middle = try #require(Region(x: 16_384, y: 16_384, width: 32_768, height: 32_768))
    for region in [nil, middle] {
      let viewport = Self.body(.viewport(Viewport(display: 3, width: 1179, height: 2556, region: region)))
      let started = Self.body(
        .streamStarted(StreamStarted(generation: 9, display: 3, width: 1179, height: 2556, region: region))
      )
      #expect(started.prefix(4) == Data([9, 0, 0, 0]))
      #expect(started.dropFirst(4) == viewport)
    }
  }

  @Test("a viewport is its display, width and height, then the part shown, 0s for the whole display")
  func viewportBytes() throws {
    let whole = Self.body(.viewport(Viewport(display: 1, width: 1179, height: 2556)))
    #expect(whole == Data([1, 0, 0, 0, 0x9B, 0x04, 0, 0, 0xFC, 0x09, 0, 0] + Array(repeating: 0, count: 8)))
    let middle = try #require(Region(x: 16_384, y: 16_384, width: 32_768, height: 32_768))
    let part = Self.body(.viewport(Viewport(display: 1, width: 1179, height: 2556, region: middle)))
    #expect(part.suffix(8) == Data([0x00, 0x40, 0x00, 0x40, 0x00, 0x80, 0x00, 0x80]))
  }
}
