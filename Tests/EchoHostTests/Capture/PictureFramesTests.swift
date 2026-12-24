import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost

@Suite(.timeLimit(.minutes(1)))
struct PictureFramesTests {
  private let viewport = Viewport(display: 1, width: 64, height: 48)
  private let streams = FakeStreams()

  private func capture(from stream: Int, at time: UInt64) async {
    streams.now.withLock { $0 = time }
    await streams.capture(from: stream)
  }

  @Test("a capture that waits while an encode is out is replaced by a newer one, so only the newest goes")
  func newestWins() async throws {
    let (picture, attached) = try await streams.started(for: viewport)
    var frames = attached
    streams.hold(.encode)
    await capture(from: 1, at: 10)
    let encode = await streams.waiting(.encode)
    await capture(from: 1, at: 20)
    await capture(from: 1, at: 30)
    streams.letThrough(.encode)
    encode?.open()
    #expect(await streams.next(of: picture, on: &frames)?.capturedAt == 10)
    #expect(await streams.next(of: picture, on: &frames)?.capturedAt == 30)
    #expect(streams.encodes == 2)
    await picture.finish()
  }

  @Test("a frame tells when its own capture came, not when it went or when one it took the place of came")
  func tellsWhenItCame() async throws {
    let (picture, attached) = try await streams.started(for: viewport)
    var frames = attached
    streams.hold(.encode)
    streams.now.withLock { $0 = 14 }
    await streams.capture(from: 1, late: 4)
    let encode = await streams.waiting(.encode)
    streams.now.withLock { $0 = 30 }
    await streams.capture(from: 1, late: 9)
    streams.now.withLock { $0 = 40 }
    await streams.capture(from: 1, late: 2)
    streams.now.withLock { $0 = 50 }
    streams.letThrough(.encode)
    encode?.open()
    let first = await streams.next(of: picture, on: &frames)
    let second = await streams.next(of: picture, on: &frames)
    #expect(first?.notes.came == 14)
    #expect(second?.capturedAt == 38)
    #expect(second?.notes.came == 40)
    #expect(second?.notes.encodeStarted == 50)
    await picture.finish()
  }

  @Test(
    "an encode still out as a new stream takes the running one's place goes nowhere, and neither does a capture that waited behind it"
  )
  func staleGoesNowhere() async throws {
    let (picture, attached) = try await streams.started(for: viewport)
    var frames = attached
    streams.hold(.encode)
    await capture(from: 1, at: 10)
    let encode = await streams.waiting(.encode)
    await capture(from: 1, at: 20)
    streams.letThrough(.encode)
    let started = try await picture.start(for: Viewport(display: 2, width: 64, height: 48))
    encode?.open()
    await streams.answered()
    await streams.drained(2)
    await capture(from: 2, at: 30)
    let frame = await streams.next(of: picture, on: &frames)
    #expect(frame?.capturedAt == 30)
    #expect(frame?.generation == started.generation)
    await picture.finish()
  }

  @Test("a capture that can't be converted is tried again a moment later, and no older picture goes in its place")
  func convertedAgain() async throws {
    let (picture, attached) = try await streams.started(for: viewport)
    var frames = attached
    await capture(from: 1, at: 10)
    #expect(await streams.next(of: picture, on: &frames)?.capturedAt == 10)
    streams.converts.withLock { $0 = false }
    await capture(from: 1, at: 20)
    let retry = await streams.sleeping(.nanoseconds(Int64(FrameLine.retryAfter)))
    #expect(streams.encodes == 1)
    streams.converts.withLock { $0 = true }
    retry?.open()
    #expect(await streams.next(of: picture, on: &frames)?.capturedAt == 20)
    await picture.finish()
  }

  @Test("a picture the encoder dropped goes again, and after three drops in a row a new encoder gives a key frame")
  func encoderMadeAgain() async throws {
    let (picture, attached) = try await streams.started(for: viewport)
    var frames = attached
    await streams.capture(from: 1)
    #expect(await streams.next(of: picture, on: &frames)?.isKey == true)
    streams.failedEncodes.withLock { $0 = FrameLine.failuresBeforeRemake }
    await capture(from: 1, at: 20)
    let frame = await streams.next(of: picture, on: &frames)
    #expect(frame?.isKey == true)
    #expect(frame?.capturedAt == 20)
    #expect(streams.encodersMade.withLock { $0 } == 2)
    await picture.finish()
  }

  @Test("when no new encoder can be made the picture stops, its stream with it, and the viewer is told")
  func noEncoder() async throws {
    let picture = streams.picture()
    let ends = picture.attach()
    var notices = ends.notices.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    streams.makesEncoder.withLock { $0 = false }
    streams.failedEncodes.withLock { $0 = FrameLine.failuresBeforeRemake }
    await streams.capture(from: 1)
    #expect(await notices.next() == .pictureFailed)
    #expect(await streams.stopped() == 1)
    let sent = streams.encodes
    await streams.capture(from: 1)
    #expect(streams.encodes == sent)
    await picture.finish()
  }

  @Test("when no new encoder can be made after a stream was replaced, the stream stopped is the one running then")
  func noEncoderAfterReplacing() async throws {
    let picture = streams.picture()
    let ends = picture.attach()
    var notices = ends.notices.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    _ = try await picture.start(for: Viewport(display: 2, width: 64, height: 48))
    streams.makesEncoder.withLock { $0 = false }
    streams.failedEncodes.withLock { $0 = FrameLine.failuresBeforeRemake }
    await streams.capture(from: 2)
    #expect(await notices.next() == .pictureFailed)
    await eventually { streams.stops.count == 2 }
    #expect(streams.stops == [1, 2])
    await picture.finish()
    #expect(streams.stops.count == 2)
  }

  @Test("new encoders that encode nothing are made only so often before the picture stops and the viewer is told")
  func encoderNeverWorks() async throws {
    let picture = streams.picture()
    let ends = picture.attach()
    var notices = ends.notices.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    streams.failedEncodes.withLock { $0 = .max }
    await streams.capture(from: 1)
    #expect(await notices.next() == .pictureFailed)
    #expect(await streams.stopped() == 1)
    #expect(streams.encodersMade.withLock { $0 } == 1 + FrameLine.remakesBeforeStop)
    await picture.finish()
  }

  @Test("while a frame waits for the link to take it none is encoded, and once it is passed on the newest capture goes")
  func waitsForTheLink() async throws {
    let picture = streams.picture()
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    await capture(from: 1, at: 10)
    await streams.drained(1)
    await capture(from: 1, at: 20)
    await capture(from: 1, at: 30)
    await streams.drained(1)
    #expect(streams.encodes == 1)
    #expect(ends.frames.count == 1)
    #expect(await streams.next(of: picture, on: &frames)?.capturedAt == 10)
    #expect(await streams.next(of: picture, on: &frames)?.capturedAt == 30)
    #expect(streams.encodes == 2)
    await picture.finish()
  }

  @Test("a key frame takes the place of a frame still waiting for the link, which never goes and stops counting")
  func keyTakesThePlace() async throws {
    let picture = streams.picture()
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    let started = try await picture.start(for: viewport)
    await capture(from: 1, at: 10)
    #expect(await streams.next(of: picture, on: &frames)?.isKey == true)
    await capture(from: 1, at: 20)
    await streams.drained(1)
    #expect(ends.frames.count == 1)
    picture.hear(.keyFrame(started.generation))
    await eventually { ends.frames.dropped == 1 }
    let key = await streams.next(of: picture, on: &frames)
    #expect(key?.isKey == true)
    #expect(key?.capturedAt == 20)
    #expect(ends.frames.dropped == 1)
    await picture.finish()
  }
}
