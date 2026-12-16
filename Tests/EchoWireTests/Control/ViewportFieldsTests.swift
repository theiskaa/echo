import EchoWire
import Foundation
import Testing

/// A stream started says the generation, then the very fields of the viewport it answers, in the same order, its ask
/// as the ask it answers, then its place.
struct ViewportFieldsTests {
  // A body as the reader sees it: the message's bytes past its header.
  private static func body(_ message: ControlMessage) -> Data {
    let bytes = message.encoded()
    return Data(bytes.dropFirst(Framing.headerSize))
  }

  @Test("a stream started is its generation, the bytes of the viewport it answers, part shown or not, then its place")
  func sharedFields() throws {
    let middle = try #require(Region(x: 16_384, y: 16_384, width: 32_768, height: 32_768))
    for region in [nil, middle] {
      let viewport = Self.body(.viewport(Viewport(display: 3, width: 1179, height: 2556, region: region, ask: 12)))
      let started = Self.body(
        .streamStarted(
          StreamStarted(generation: 9, display: 3, width: 1179, height: 2556, region: region, answers: 12, place: 5)
        )
      )
      #expect(started.prefix(4) == Data([9, 0, 0, 0]))
      #expect(
        started.dropFirst(4)
          .dropLast(4) == viewport
      )
      #expect(started.suffix(4) == Data([5, 0, 0, 0]))
    }
  }

  @Test("a viewport is its display, width and height, then the part shown, 0s for the whole display, then its ask")
  func viewportBytes() throws {
    let whole = Self.body(.viewport(Viewport(display: 1, width: 1179, height: 2556, ask: 0x0102_0304)))
    #expect(
      whole
        == Data([1, 0, 0, 0, 0x9B, 0x04, 0, 0, 0xFC, 0x09, 0, 0] + Array(repeating: 0, count: 8) + [4, 3, 2, 1])
    )
    let middle = try #require(Region(x: 16_384, y: 16_384, width: 32_768, height: 32_768))
    let part = Self.body(.viewport(Viewport(display: 1, width: 1179, height: 2556, region: middle, ask: 2)))
    #expect(part.suffix(12) == Data([0x00, 0x40, 0x00, 0x40, 0x00, 0x80, 0x00, 0x80, 2, 0, 0, 0]))
  }

  @Test("a viewport's ask and a start's answers read back as they were written, the largest too")
  func roundTrip() throws {
    let middle = try #require(Region(x: 16_384, y: 16_384, width: 32_768, height: 32_768))
    for number in [UInt32(0), 1, 7, .max] {
      let messages: [ControlMessage] = [
        .viewport(Viewport(display: 2, width: 640, height: 480, region: middle, ask: number)),
        .streamStarted(StreamStarted(generation: 4, display: 2, width: 640, height: 480, answers: number)),
      ]
      for message in messages {
        let bytes = message.encoded()
        #expect(try ControlMessage.decode(kind: bytes[4], body: bytes.dropFirst(Framing.headerSize)) == message)
      }
    }
  }

  @Test("a viewport or a start of version 4, with no number at its end, is refused as ending early")
  func versionFourLength() {
    for message in [
      ControlMessage.viewport(Viewport(display: 1, width: 64, height: 64, ask: 1)),
      .streamStarted(StreamStarted(generation: 1, display: 1, width: 64, height: 64, answers: 1)),
    ] {
      let bytes = message.encoded()
      let short = bytes.dropFirst(Framing.headerSize)
        .dropLast(4)
      #expect(throws: WireError.truncated) {
        try ControlMessage.decode(kind: bytes[4], body: short)
      }
    }
  }
}
