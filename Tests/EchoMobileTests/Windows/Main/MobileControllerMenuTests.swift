import EchoFront
import EchoFrontTestSupport
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Testing

@testable import EchoLink
@testable import EchoMobile

/// What the menu bar's items with keys do in the window from wherever it stands, and when each applies.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct MobileControllerMenuTests {
  private let choices = PreferenceStore.inMemory()
  private let studio = PairedMac(name: "Studio", address: "Studio.local", key: .sample("Studio"), mayConnectHere: false)

  // A window over Studio, paired and listed by a look that ended, or with nothing paired for someone `new` to Echo, on
  // a device with `camera`; every dial finds `link`, or nobody.
  private func window(
    new: Bool = false,
    over link: EchoLink.Link? = nil,
    camera: ScanCamera = .none
  ) async throws -> MobileController {
    let identity = Identity.sample("iPad")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    if !new {
      try await store.remember(studio)
    }
    let controller = MobileController(
      device: .success(ThisDevice(identity: identity, store: store)),
      kind: .iPad,
      search: MacSearch(nearby: Nearby { [] }, tailnet: Tailnet(macs: { [] }), ask: { _, _, _ in .noAnswer }),
      preferences: MobilePreferences(choices, kind: .iPad),
      seams: .test(
        clock: ManualClock(),
        dial: { _, _, _, _, _ async throws(LinkError) in
          guard let link else {
            throw .closed
          }
          return link
        },
        camera: camera
      )
    )
    controller.enter(.active)
    await untilObserved { controller.state.home.everyMac.isEmpty == new && !controller.search.isLooking }
    return controller
  }

  @Test("adding a Mac closes what is over the window, and keeps a name being typed")
  func addingTakesTheWindow() async throws {
    let over: [(String, MobileEvent)] = [
      ("Settings", .openSettings), ("Customize Keys", .customizeKeys), ("Gestures", .showGestures),
      ("Actions", .openPalette),
    ]
    for (name, event) in over {
      let controller = try await window()
      controller.send(event)
      #expect(controller.menu.addsMac, "Add a Mac is off over \(name)")
      controller.send(.main(.select(.add)))
      let state = controller.state
      #expect(state.settings == nil && state.gestures == nil && state.palette == nil, "\(name) stayed up")
      #expect(state.scan != nil, "no sheet came up over \(name)")
      #expect(!controller.menu.addsMac)
    }
    let controller = try await window()
    controller.send(.scan(.typeName))
    controller.send(.typed("garage"))
    let typing = controller.state.scan
    controller.send(.main(.select(.add)))
    #expect(controller.state.scan == typing)
  }

  @Test("Add a Mac rests while a page of the introduction shows, and puts no sheet over it")
  func addingRestsUnderTheIntroduction() async throws {
    let controller = try await window(new: true)
    await untilObserved { controller.state.introduction != nil }
    #expect(!controller.menu.addsMac)
    controller.send(.main(.select(.add)))
    #expect(controller.state.scan == nil)
    controller.send(.main(.introduction(.skip)))
    #expect(controller.menu.addsMac)
  }

  @Test("asked to add a Mac again while the sheet waits for Allow, nothing changes")
  func askedAgainWhileWaiting() async throws {
    let garage = KeyHash.sample("Garage")
    let (link, host, close) = Link.memoryPair(viewer: .sample("iPad"), host: garage)
    defer { close() }
    let controller = try await window(over: link, camera: .test())
    controller.send(.main(.select(.add)))
    await untilObserved { controller.state.scan != nil }
    controller.send(.scan(.read(CodeText(Invite.sample(for: garage, host: "garage.local").text))))
    controller.send(.main(.select(.add)))
    try #require(await host.saysHello())
    try await host.control.send(.welcome(Welcome(name: "Garage", paired: false)))
    await untilObserved { controller.stage?.visit.shown?.chrome.message?.isBusy == false }
    #expect(controller.state.scan?.wait != nil)
  }
}
