import EchoTestSupport
import EchoWire
import Testing

@testable import EchoLink
@testable import EchoViewer

extension ViewerSessionTests {
  @Test("a Mac forgotten while its welcome is on the way stays forgotten once it comes and the visit is torn down")
  func forgetDuringWelcome() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    try await store.remember(PairedMac(name: "work", address: "work.local", key: hostKey, mayConnectHere: false))
    let moments = Told<String>()
    let session = try makeSession(
      store: store,
      dial: { _, _, _, _, _ in viewer },
      report: { state in
        if case .connected = state {
          moments.record("in")
        }
      }
    )
    // Unstructured: the visit runs beside the test, which forgets the Mac while the welcome is held, then ends it.
    let visit = Task {
      let ending = await session.connect(to: "work.local", called: "work", expecting: hostKey) { _ in true }
      moments.record("ended")
      return ending
    }
    #expect(try await host.saysHello())
    try await store.stopOpening(hostKey)
    try await host.control.send(.welcome(Welcome(name: "work", paired: true)))
    await moments.until { moments.last != nil }
    visit.cancel()
    _ = await visit.value
    close()
    #expect(await store.mac(with: hostKey) == nil)
    #expect(moments.all.first == "ended")
  }
}
