import EchoFront
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoMobile
@testable import EchoUI

extension MobileController {
  /// Studio paired, visited and controlled, its picture drawn.
  ///
  /// - Parameter clock: The clock everything is timed on.
  /// - Returns: The controller, its stage, the Mac, which names its windows, and what ends the link.
  /// - Throws: What the link throws, or an issue when there is no stage.
  static func controllingStudio(
    clock: ManualClock
  ) async throws -> (MobileController, StageController, NamingMac, @Sendable () -> Void) {
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: .sample("Studio"), mayConnectHere: false)
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studio.key)
    let identity = Identity.sample("iPad")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(studio)
    let controller = MobileController(
      device: .success(ThisDevice(identity: identity, store: store)),
      kind: .iPad,
      search: MacSearch(
        nearby: Nearby { NearbyLook(macs: [], browse: .underWay(after: .zero)) },
        tailnet: Tailnet(macs: { [] }),
        ask: { _, _, _ in .noAnswer }
      ),
      preferences: .introduced(.inMemory(), kind: .iPad),
      seams: .test(clock: clock, dial: { _, _, _, _, _ in viewer }, hardwareKeyboard: false)
    )
    controller.enter(.active)
    await untilObserved { controller.state.home.everyMac.count == 1 }
    controller.send(.main(.open(id: "Studio.local")))
    try await host.welcome()
    try await host.welcomeAgain()
    try await host.startPicture()
    try await host.video.send(.picture())
    let mac = NamingMac(host)
    await untilObserved { controller.state.isOnStage }
    let stage = try #require(controller.stage)
    stage.pane.input.keyChanged(true, for: stage)
    controller.send(.toggleControl)
    await untilObserved { stage.pane.input.controlling }
    return (controller, stage, mac, close)
  }
}
