import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoViewer

struct PlaybackTests {
  private static let start: UInt64 = 1_000_000_000

  // A playback at a host time the test moves, drawing into a sink that says each draw and never lands one.
  private static func playback(
    on clock: ManualClock,
    at host: Recorder<UInt64>
  ) async -> (Playback, AsyncStream<Void>.Iterator) {
    let (draws, drew) = AsyncStream<Void>.makeStream()
    let playback = Playback(clock: clock, now: { host.last ?? start })
    let sink = PictureSink { _, _, _ in
      drew.yield()
      return true
    }
    await playback.use(sink)
    return (playback, draws.makeAsyncIterator())
  }

  @Test(
    "a picture that comes within a refresh of the last waits, and is drawn when its time comes on the clock",
    .enabled(if: Frame.pictureDecodes)
  )
  func waitsForItsTime() async {
    let clock = ManualClock()
    let host = Recorder<UInt64>()
    var (playback, draws) = await Self.playback(on: clock, at: host)
    #expect(await playback.present(.picture(id: 1), draws: true) { _, _ in })
    await draws.next()
    #expect(clock.sleeping == 0)
    #expect(await playback.present(.picture(id: 2), draws: true) { _, _ in })
    await eventually { clock.sleeping == 1 }
    host.record(Self.start + PresentPacing<Int>.fastest)
    clock.advance(by: .nanoseconds(Int64(PresentPacing<Int>.fastest)))
    await draws.next()
    #expect(clock.sleeping == 0)
  }

  @Test("a picture that isn't drawn is kept, and drawn again when asked", .enabled(if: Frame.pictureDecodes))
  func keptForRedraw() async {
    let clock = ManualClock()
    let host = Recorder<UInt64>()
    var (playback, draws) = await Self.playback(on: clock, at: host)
    #expect(await !playback.redraw())
    #expect(await playback.present(.picture(id: 1), draws: false) { _, _ in })
    #expect(clock.sleeping == 0)
    #expect(await playback.redraw())
    await draws.next()
  }

  @Test(
    "a picture the sink takes is told drawn once drawn, and one it doesn't take is not",
    .enabled(if: Frame.pictureDecodes)
  )
  func drawnOnlyWhenTaken() async {
    let playback = Playback(clock: ManualClock(), now: { Self.start })
    let takes = Recorder<Bool>()
    await playback.use(
      PictureSink { _, _, landed in
        guard takes.last == true else {
          return false
        }
        landed(Self.start, true)
        return true
      }
    )
    let drawn = Recorder<Int>()
    let decoded = await playback.present(
      .picture(id: 1),
      draws: true,
      drawn: { _ in drawn.record(1) },
      shown: { _, _ in }
    )
    #expect(decoded)
    #expect(drawn.all.isEmpty)
    takes.record(true)
    #expect(await playback.redraw { _ in drawn.record(2) })
    #expect(drawn.all == [2])
  }

  @Test(
    "a picture the GPU failed is never told drawn, and is drawn once more while it is the newest",
    .enabled(if: Frame.pictureDecodes)
  )
  func failedNotDrawn() async {
    let playback = Playback(clock: ManualClock(), now: { Self.start })
    let draws = Recorder<Bool>()
    await playback.use(
      PictureSink { _, _, landed in
        // The GPU fails the first draw, and draws the next.
        let drew = !draws.all.isEmpty
        draws.record(drew)
        landed(Self.start, drew)
        return true
      }
    )
    let drawn = Recorder<Int>()
    _ = await playback.present(.picture(id: 1), draws: true, drawn: { _ in drawn.record(1) }, shown: { _, _ in })
    await eventually { draws.all.count == 2 }
    await eventually { drawn.all == [1] }
    #expect(draws.all == [false, true])
    #expect(drawn.all == [1])
  }
}
