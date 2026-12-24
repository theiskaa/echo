import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// Each session's pictures told apart from the session before's, from the moment its gate stands.
@Suite(.timeLimit(.minutes(1)), .enabled(if: Frame.pictureDecodes))
@MainActor
struct VisitSessionPicturesTests {
  // The visits' waits, which pass only as a test moves it.
  private let clock = ManualClock()
  private let first = DisplayInfo.retina(id: 1, name: "", width: 32, height: 32)
  private let left = Region(x: 0, y: 0, width: 20000, height: 20000)

  @Test("a reconnect's first picture is kept after a later generation of the session before, nothing chosen meanwhile")
  func firstPictureKept() async throws {
    let (front, visit, mac, macAgain, close) = try await reconnecting(placesGenerations: false)
    defer { close() }
    try await mac.control.send(.streamStarted(StreamStarted(generation: 5, display: 1, width: 64, height: 64)))
    try await mac.video.send(.picture(generation: 5))
    await eventually { front.kept.last().generation == 5 }
    try await reconnect(visit, mac: macAgain)
    try await macAgain.control.send(.displays(Displays(firstOf: [first])))
    try await macAgain.control.send(.streamStarted(StreamStarted(generation: 1, display: 1, width: 64, height: 64)))
    try await macAgain.video.send(.picture(generation: 1))
    await eventually { front.kept.last().generation == 1 }
  }

  @Test("a generation the new session starts before it lists its displays is placed as one of the new session")
  func earlyStartOfNewSession() async throws {
    let (front, visit, mac, macAgain, close) = try await reconnecting(placesGenerations: true)
    defer { close() }
    let started = StreamStarted(generation: 1, display: 1, width: 64, height: 64, region: left)
    try await mac.control.send(.streamStarted(started))
    await eventually { front.placed.count == 1 }
    let before = try #require(front.placedSessions.last)
    try await reconnect(visit, mac: macAgain)
    try await macAgain.control.send(.streamStarted(StreamStarted(generation: 1, display: 1, width: 64, height: 64)))
    await eventually { front.placed.count == 2 }
    #expect(front.placedSessions.last == before + 1)
  }

  // A visit to Studio showing its one display, whose next dial reaches `macAgain`.
  private func reconnecting(
    placesGenerations: Bool
  ) async throws -> (RecordedFront, Visit, mac: Link, macAgain: Link, close: () -> Void) {
    let ((link, mac), (again, macAgain), close) = RecordedFront.studioPairs()
    let front = try await RecordedFront.home(paired: [RecordedFront.studio], dials: [.success(link), .success(again)])
    front.placesGenerations = placesGenerations
    let visit = front.openStudio(on: clock)
    try await mac.welcome()
    try await mac.control.send(.displays(Displays(firstOf: [first])))
    await eventually { visit.state.watched?.display?.id == first.id }
    return (front, visit, mac, macAgain, close)
  }

  // The session drops and the next lets the viewer in.
  private func reconnect(_ visit: Visit, mac: Link) async throws {
    let drained = visit.pause()
    await clock.passLastCopy(beside: ManualClock.sessionWaits)
    await drained?.value
    visit.resume()
    try await mac.welcome()
  }
}
