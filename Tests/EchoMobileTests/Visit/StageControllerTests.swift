import CryptoKit
import EchoFront
import EchoLink
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoMobile

@MainActor
struct StageControllerTests {
  private let viewerKey = KeyHash(bytes: Data(SHA256.hash(data: Data("iPad".utf8))))
  private let hostKey = KeyHash(bytes: Data(SHA256.hash(data: Data("Studio".utf8))))

  @Test("the picture's shape is the display's, kept while reconnecting and gone when the visit ends")
  func shapeFollowsDisplay() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let (held, letGo) = AsyncStream<Void>.makeStream()
    let dials = Recorder<Int>()
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: hostKey, mayConnectHere: false)
    // The first dial reaches Studio. The second, as the visit reconnects, waits until the test lets it go, then finds
    // another Mac's key there, which ends the visit.
    let stage = try await makeStage(paired: [studio]) { _, _, _, _, _ throws(LinkError) in
      dials.record(1)
      guard dials.all.count > 1 else {
        return viewer
      }
      for await _ in held {}
      throw .otherKey("Studio")
    }
    let (visit, pane) = (stage.visit, stage.pane)
    visit.connect(to: "Studio.local", called: "Studio", expecting: hostKey)
    #expect(pane.shape == nil)
    guard case .hello = try await host.control.receive() else {
      Issue.record("no hello came")
      return
    }
    try await host.control.send(.welcome(Welcome(name: "Studio", paired: true)))
    let display = DisplayInfo(id: 1, name: "", pixelWidth: 3456, pixelHeight: 2234, pointWidth: 1728, pointHeight: 1117)
    try await host.control.send(.displays(Displays(firstOf: [display])))
    let shape = CGSize(width: 3456, height: 2234)
    await eventually { pane.shape == shape }
    close()
    await eventually { dials.all.count == 2 }
    #expect(visit.shown?.letIn == true)
    #expect(pane.shape == shape)
    letGo.finish()
    await eventually { visit.shown?.ended == true }
    #expect(pane.shape == nil)
  }

  private func makeStage(
    paired: [PairedMac] = [],
    dial: @escaping ViewerSession.Dial
  ) async throws -> StageController {
    let identity = Identity.sample("iPad")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    for mac in paired {
      try await store.remember(mac)
    }
    let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
    return StageController(
      device: ThisIPad(identity: identity, store: store),
      preferences: MobilePreferences(defaults),
      dial: dial
    ) {}
  }
}
