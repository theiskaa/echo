import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoViewer

extension ViewerSessionTests {
  @Test(
    "a picture the window doesn't take never counts as shown, and once it takes the picture again, it does",
    .enabled(if: Frame.pictureDecodes)
  )
  func refusedPictureNotShown() async throws {
    let reports = Told<ViewerState>()
    let session = try makeSession { reports.record($0) }
    let draws = Told<Bool>()
    let takes = Recorder<Bool>()
    // A window whose gate is held, as before the stage places its generation: every draw is tried, and none taken
    // until the gate lets it through.
    let sink = PictureSink { _, _, landed in
      let took = takes.last == true
      draws.record(took)
      if took {
        landed(HostTime.now(), true)
      }
      return took
    }
    await session.show(with: sink)
    try await withSession(session) { host in
      try await host.startPicture()
      try await host.video.send(.picture())
      await draws.until { !draws.all.isEmpty }
      await settle()
      #expect(!reports.all.contains(where: Self.shown))
      takes.record(true)
      await session.redraw()
      await reports.until { reports.all.contains(where: Self.shown) }
    }
  }

  @Test(
    "the stats' data is what this link brought, over the time since it started",
    .enabled(if: Frame.pictureDecodes)
  )
  func dataSinceLink() async throws {
    let reports = Told<ViewerState>()
    let clock = ManualClock()
    let session = try makeSession(clock: clock) { reports.record($0) }
    session.showStats(true)
    let draws = Told<Bool>()
    let sink = PictureSink { _, _, landed in
      landed(HostTime.now(), true)
      draws.record(true)
      return true
    }
    await session.show(with: sink)
    try await withSession(session) { host in
      host.answer()
      try await host.startPicture()
      await reports.until { Self.watched(reports.last)?.roundTrip != nil }
      // A picture a second, until one has been drawn and timed before the second's stats are worked out.
      while Self.watched(reports.last)?.stats == nil {
        let drawn = draws.all.count
        try await host.video.send(.picture())
        await draws.until { draws.all.count > drawn }
        await advance(clock, quarters: 4)
        await loopsAsleep(on: clock)
      }
      // The rate is timed by the Mac's own clock, not the test's: within this suite's minute it is never less.
      let bytes = FrameRecord(.picture(), received: 0).bytes
      #expect(try #require(Self.watched(reports.last)?.stats).bytesPerSecond > bytes / 60)
    }
  }

  private static func watched(_ state: ViewerState?) -> Watching? {
    guard case .connected(let watching) = state else {
      return nil
    }
    return watching
  }

  // Whether a report says the picture is shown.
  private static func shown(_ state: ViewerState) -> Bool {
    guard case .connected(let watching) = state else {
      return false
    }
    return watching.pictureShown
  }
}
