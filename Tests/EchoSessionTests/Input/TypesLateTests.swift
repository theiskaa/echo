import EchoLink
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost
@testable import EchoViewer

/// That the shared Mac posts typing that waited out a stall, said to a viewer as it wants the focus there: only while
/// the focus is followed does the Mac know where such typing may still go.
@Suite(.timeLimit(.minutes(1)))
struct TypesLateTests {
  @Test("a viewer that wants the focus on the shared Mac hears that it types what came late")
  func toldAsFocusIsWanted() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: KeyHash.sample("work"))
    let reports = Recorder<ViewerState>()
    let session = ViewerSession.sample(
      seal: TestSeal.make(),
      name: "iPhone",
      device: .iPhone,
      report: { reports.record($0) }
    )
    let typesLate = { () -> Bool? in
      guard case .connected(let watching) = reports.last else {
        return nil
      }
      return watching.typesLate
    }
    async let shared: Void? = try? HostSession.run(host)
    async let watching: Void? = try? session.run(viewer, name: "work")
    await eventually { typesLate() == false }
    session.wantFocus(true)
    await eventually { typesLate() == true }
    close()
    _ = await watching
    _ = await shared
  }
}
