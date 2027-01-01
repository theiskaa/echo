import EchoWire
import Testing

@testable import EchoFront

/// The parts of the display recent generations showed, told apart by session.
struct PicturePartsTests {
  @Test("a generation's part is found only for its own session and display, and only the last few are kept")
  func partsBySession() throws {
    let left = try #require(Region(x: 0, y: 0, width: 20000, height: 20000))
    let right = try #require(Region(x: 40000, y: 0, width: 20000, height: 20000))
    var parts = PictureParts()
    parts.started(StreamStarted(generation: 1, display: 1, width: 64, height: 64, region: left), session: 0)
    parts.started(StreamStarted(generation: 1, display: 1, width: 64, height: 64, region: right), session: 1)
    #expect(parts.part(of: 1, session: 0, display: 1)?.region == left)
    #expect(parts.part(of: 1, session: 1, display: 1)?.region == right)
    #expect(parts.part(of: 1, session: 1, display: 2) == nil)
    for generation in UInt32(2)...4 {
      parts.started(StreamStarted(generation: generation, display: 1, width: 64, height: 64), session: 1)
    }
    #expect(parts.part(of: 1, session: 0, display: 1) == nil)
    #expect(parts.last?.generation == 4)
    parts.forget(keepsLast: true)
    #expect(parts.all.map(\.generation) == [4])
    parts.forget()
    #expect(parts.isEmpty)
  }
}
