import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoLink

extension AdmissionTests {
  @Test(
    "a device that gives no name is called by the kind it said it is",
    arguments: [(ViewerKind.mac, "A Mac"), (.iPhone, "An iPhone"), (.iPad, "An iPad")]
  )
  func unnamedByKind(device: ViewerKind, called: String) async throws {
    let (viewer, host, _) = Link.memoryPair(viewer: KeyHash.sample("viewer"), host: KeyHash.sample("host"))
    async let admitted = Admission.admit(
      host,
      as: "work",
      paired: true,
      approval: Approval(begin: { true }, ask: { _ in true }, remember: { _ in }),
      pause: ManualClock.never
    )
    _ = try await Admission.enter(
      viewer,
      calling: "work",
      as: " ",
      device: device,
      knowsMac: true,
      pause: ManualClock.never
    ) { _ in true }
    #expect(try await admitted == Hello(name: called, device: device))
  }
}
