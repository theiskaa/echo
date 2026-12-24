import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront

/// When a visit keeps this device's screen lit.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitScreenAwakeTests {
  // The visit's waits, which pass only as a test moves it.
  private let clock = ManualClock()

  @Test("a picture keeps the screen lit only in sight, so not under the list of Macs, and again once it is back")
  func covered() async throws {
    let (link, mac, close) = RecordedFront.studioPair()
    defer { close() }
    let front = try await RecordedFront.home(paired: [RecordedFront.studio], dials: [.success(link)])
    front.awake = .screen(quietAfter: .seconds(300))
    let visit = front.openStudio(on: clock)
    let studio = AnsweringMac(mac)
    try await studio.letIn()
    await eventually { visit.shown?.letIn == true }
    visit.cover(true)
    // A frame large enough to be the Mac's screen changing, which needn't decode to count.
    let change = Frame(
      id: 1,
      generation: 1,
      flags: .keyFrame,
      qp: 30,
      capturedAt: 1,
      encodedAt: 2,
      parameterSets: [],
      units: Data(count: 4_000)
    )
    try await mac.video.send(try #require(change))
    await clock.pass(.seconds(1), answeredBy: studio)
    await eventually { visit.state.screenAwake }
    #expect(!visit.screenAwake)
    visit.cover(false)
    #expect(visit.screenAwake)
    visit.cover(true)
    #expect(!visit.screenAwake)
    visit.disconnect()
  }
}
