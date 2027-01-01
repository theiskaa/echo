import EchoWire
import Testing

@testable import EchoHost

// The pointer comes and goes in the running picture, as the viewer may control this Mac or not.
extension PictureStreamTests {
  @Test("the pointer comes into the running picture with no new stream, and nothing captured before goes after it")
  func pointerComes() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    var restarts = ends.restarts.makeAsyncIterator()
    let first = try await picture.start(for: viewport, by: ends.number)
    #expect(await streams.frame(of: picture, from: 1, on: &frames) != nil)
    await picture.handle(.pointer(true, from: ends.number))
    #expect(await restarts.next() != nil)
    let changed = try await picture.start(for: viewport, by: ends.number)
    #expect(changed.generation != first.generation)
    #expect(streams.streams == 1)
    #expect(streams.pointers.withLock { $0 } == [false, true])
    let next = await streams.frame(of: picture, from: 1, on: &frames)
    #expect(next?.generation == changed.generation)
    #expect(next?.isKey == true)
    await picture.finish()
  }

  @Test("the pointer changing while the picture starts is changed in it once it runs")
  func pointerWhileStarting() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var restarts = ends.restarts.makeAsyncIterator()
    streams.hold(.start)
    async let first = picture.start(for: viewport, by: ends.number)
    let start = try #require(await streams.waiting(.start))
    await picture.handle(.pointer(true, from: ends.number))
    start.open()
    _ = try await first
    #expect(await restarts.next() != nil)
    _ = try await picture.start(for: viewport, by: ends.number)
    #expect(streams.pointers.withLock { $0 } == [false, true])
    await picture.finish()
  }

  @Test("a picture kept says whether it shows the pointer now, and the session before changes it no more")
  func pointerKept() async throws {
    let picture = streams.picture(hiding: hidden)
    let last = picture.attach()
    _ = try await picture.start(for: viewport, by: last.number)
    await picture.handle(.pointer(true, from: last.number))
    #expect(await picture.hold())
    let next = picture.attach()
    await picture.handle(.pointer(false, from: last.number))
    _ = try await picture.start(for: viewport, by: next.number)
    #expect(streams.pointers.withLock { $0 } == [false, true])
    await picture.finish()
  }
}
