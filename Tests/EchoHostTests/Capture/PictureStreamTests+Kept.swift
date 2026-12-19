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
    let picture = streams.picture(hiding: hidden)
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

  @Test(
    "a viewport the last session showed that comes once the picture was kept starts nothing, and the next session's first frame is a key frame"
  )
  func lateViewportAfterKept() async throws {
    let picture = streams.picture(hiding: hidden)
    let last = picture.attach()
    var frames = last.frames.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    #expect(await streams.frame(of: picture, from: 1, on: &frames) != nil)
    await picture.hold()
    let late = await Result { () async throws(HostError) in try await picture.start(for: viewport, by: last.number) }
    try #require(late == .failure(.captureFailed))
    let ends = picture.attach()
    var next = ends.frames.makeAsyncIterator()
    // Another viewport that runs on the same stream at the same size, so nothing but the session saying what it shows
    // asks for a key frame.
    _ = try await picture.start(for: Viewport(display: 1, width: 128, height: 96))
    #expect(await next.next()?.isKey == true)
    await picture.finish()
  }

  @Test(
    "a viewport the last session showed that comes once the next session attached starts nothing, and the next one starts on the same stream"
  )
  func lateViewportAfterNextAttached() async throws {
    let picture = streams.picture(hiding: hidden)
    let last = picture.attach()
    var frames = last.frames.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    #expect(await streams.frame(of: picture, from: 1, on: &frames) != nil)
    await picture.hold()
    let ends = picture.attach()
    var next = ends.frames.makeAsyncIterator()
    // Another size, which would start a stream of its own were it taken.
    let wider = Viewport(display: 1, width: 256, height: 192)
    let late = await Result { () async throws(HostError) in try await picture.start(for: wider, by: last.number) }
    try #require(late == .failure(.captureFailed))
    _ = try await picture.start(for: Viewport(display: 1, width: 128, height: 96), by: ends.number)
    #expect(streams.streams == 1)
    #expect(await next.next()?.isKey == true)
    await picture.finish()
  }

  @Test("each session attached is numbered after the one before, so no number is ever the same as one that went")
  func attachmentsNumbered() async throws {
    let picture = streams.picture(hiding: hidden)
    let numbers = [1, 2, 3, 4].map { _ in picture.attach().number }
    #expect(numbers == numbers.sorted())
    #expect(Set(numbers).count == numbers.count)
    await picture.finish()
  }

  @Test("a cap heard through a session whose frames are gone never holds back a later one, whatever took their place")
  func capFromAGoneSession() async throws {
    let picture = streams.picture(hiding: hidden)
    let gone = picture.attach().number
    _ = try await picture.start(for: viewport)
    await picture.hold()
    // Two sessions on: the first one's frames are gone, and the last one's may sit where they were.
    let between = picture.attach().number
    let now = picture.attach().number
    #expect(gone < between && between < now)
    await picture.handle(.cap(.fifteen, from: gone))
    #expect(await picture.capGap == nil)
    await picture.finish()
  }

  @Test("a cap the last session heard, dealt with after the picture was kept, never holds back the next session")
  func capAfterKept() async throws {
    let picture = streams.picture(hiding: hidden)
    let last = picture.attach()
    _ = try await picture.start(for: viewport)
    await picture.hold()
    let ends = picture.attach()
    await picture.handle(.cap(.thirty, from: ends.number))
    await picture.handle(.cap(.fifteen, from: last.number))
    #expect(await picture.capGap == 1_000_000_000 / 30)
    await picture.handle(.cap(.sixty, from: ends.number))
    await picture.handle(.cap(.fifteen, from: last.number))
    #expect(await picture.capGap == nil)
    await picture.finish()
  }
}
