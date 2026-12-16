import EchoLink
import EchoWire
import Testing

@testable import EchoHost

extension Picture {
  // The gap the viewer's cap keeps between new pictures; nil while it keeps none.
  fileprivate var capGap: UInt64? {
    line.schedule.spacing?.gap
  }
}

// A picture kept for the same viewer's next session: what the session before began or asked finishes after it was
// kept, and the next session still gets its first frame whole, at the rate it asks for.
extension PictureStreamTests {
  @Test("a start the last session began that ends after the picture was kept leaves the next session a key frame")
  func startEndsAfterKept() async throws {
    let picture = picture()
    let last = picture.attach()
    var frames = last.frames.makeAsyncIterator()
    streams.hold(.list)
    async let begun = Result { () async throws(HostError) in try await picture.start(for: viewport) }
    let listing = await streams.waiting(.list)
    streams.letThrough(.list)
    await picture.hold()
    #expect(await frames.next() == nil)
    let ends = picture.attach()
    var next = ends.frames.makeAsyncIterator()
    listing?.open()
    _ = try await begun.get()
    // A capture while the next session hasn't said what it shows goes nowhere yet, and is kept.
    await streams.capture(from: 1)
    #expect(streams.encodes == 0)
    // It shows the same picture by another viewport, which runs on the same stream at the same size: the picture kept
    // goes to it whole, with no capture after.
    _ = try await picture.start(for: Viewport(display: 1, width: 128, height: 96))
    #expect(streams.streams == 1)
    #expect(await next.next()?.isKey == true)
    #expect(streams.encodes == 1)
    await picture.finish()
  }

  @Test("a cap the last session heard, dealt with after the picture was kept, never holds back the next session")
  func capAfterKept() async throws {
    let picture = picture()
    let last = picture.attach()
    _ = try await picture.start(for: viewport)
    await picture.hold()
    let ends = picture.attach()
    await picture.handle(.cap(.thirty, from: ObjectIdentifier(ends.frames)))
    await picture.handle(.cap(.fifteen, from: ObjectIdentifier(last.frames)))
    #expect(await picture.capGap == 1_000_000_000 / 30)
    await picture.handle(.cap(.sixty, from: ObjectIdentifier(ends.frames)))
    await picture.handle(.cap(.fifteen, from: ObjectIdentifier(last.frames)))
    #expect(await picture.capGap == nil)
    await picture.finish()
  }
}
