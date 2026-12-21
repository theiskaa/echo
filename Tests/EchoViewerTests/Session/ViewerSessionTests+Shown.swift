import EchoLink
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

  // Whether a report says the picture is shown.
  private static func shown(_ state: ViewerState) -> Bool {
    guard case .connected(let watching) = state else {
      return false
    }
    return watching.pictureShown
  }
}
