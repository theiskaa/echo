import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoViewer

struct FrameDecoderTests {
  @Test("an ordinary frame that fails takes the decoder with it, so the one key frame asked for next gets a new one")
  func startsAgain() throws {
    let key = Frame.picture()
    var decoder = FrameDecoder()
    let first = decoder.decode(key)
    try #require(first != nil)
    let broken = decoder.decode(try Self.ordinary(units: Data([0, 0, 0, 4, 2, 1, 0, 0])))
    #expect(broken == nil)
    // With no parameter sets of its own it decodes only where the decoder before it still stands.
    let stale = decoder.decode(try Self.ordinary(units: key.units))
    #expect(stale == nil)
    let next = decoder.decode(key)
    #expect(next != nil)
  }

  private static func ordinary(units: Data) throws -> Frame {
    try #require(
      Frame(id: 2, generation: 1, flags: [], qp: 40, capturedAt: 1, encodedAt: 2, parameterSets: [], units: units)
    )
  }
}
