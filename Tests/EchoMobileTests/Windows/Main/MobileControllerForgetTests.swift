import EchoFront
import EchoFrontTestSupport
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoMobile

/// What Forget does to the visit to the Mac it forgets.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct MobileControllerForgetTests {
  private let choices = PreferenceStore.inMemory()
  private let work = PairedMac(name: "Work", address: "Work.local", key: KeyHash.sample("Work"), mayConnectHere: false)

  @Test(
    "Forget leaves the visit to the Mac it forgets at once, even with a card asking to bring what it copied",
    .enabled(if: Frame.pictureDecodes)
  )
  func forgetLeavesAtOnce() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: work.key)
    defer { close() }
    let identity = Identity.sample("iPhone")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(work)
    let preferences = MobilePreferences.introduced(choices, kind: .iPhone)
    preferences.pointing[work.choiceID] = .touch
    let controller = MobileController(
      device: .success(ThisDevice(identity: identity, store: store)),
      kind: .iPhone,
      search: MacSearch(nearby: Nearby { [] }, tailnet: Tailnet(macs: { [] }), ask: { _, _, _ in .noAnswer }),
      preferences: preferences,
      seams: .test(clock: ManualClock(), dial: { _, _, _, _, _ in viewer })
    )
    controller.enter(.active)
    await untilObserved { controller.state.home.everyMac.count == 1 }
    controller.send(.main(.open(id: "Work.local")))
    let mac = AnsweringMac(host)
    try await mac.showPicture()
    let stage = try #require(controller.stage)
    let visit = stage.visit
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    stage.pane.input.keyChanged(true, for: stage)
    visit.send(.control)
    await untilObserved { stage.pane.input.controlling }
    stage.pane.input.keyChanged(true, inFront: false, for: stage)
    let report = try #require(FilesOffered(id: 1, purpose: .pastedFiles, items: 1, bytes: 400, name: "report.pdf"))
    try await host.control.send(.filesOffered(report))
    await untilObserved { visit.shown?.chrome.transfer?.mark == .offered }
    controller.send(.settings(.forgetOpened(work.choiceID)))
    // What was kept for the Mac goes only once its key is forgotten, after the visit to it was left.
    await untilObserved { preferences.pointing[work.choiceID] == nil }
    #expect(visit.visiting == nil)
  }

  @Test("forgetting the Mac being visited, another Mac's page over it, brings the home in front and looks for the Macs")
  func forgetLandsHome() async throws {
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: .sample("Studio"), mayConnectHere: false)
    let (viewer, host, close) = Link.memoryPair(viewer: .sample("iPad"), host: studio.key)
    defer { close() }
    let looks = Recorder<Int>()
    let identity = Identity.sample("iPad")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(work)
    try await store.remember(studio)
    let controller = MobileController(
      device: .success(ThisDevice(identity: identity, store: store)),
      kind: .iPad,
      search: MacSearch(
        nearby: Nearby(macs: {
          looks.record(1)
          return []
        }),
        tailnet: Tailnet(macs: { [] }),
        ask: { _, _, _ in .noAnswer }
      ),
      preferences: .introduced(choices, kind: .iPad),
      seams: .test(clock: ManualClock(), dial: { _, _, _, _, _ in viewer })
    )
    controller.enter(.active)
    await untilObserved { controller.state.home.everyMac.count == 2 && controller.state.home.looking == nil }
    controller.send(.main(.open(id: "Studio.local")))
    try await host.letIn()
    await untilObserved { controller.stage?.visit.shown?.letIn == true }
    controller.send(.main(.select(.mac("Work.local"))))
    #expect(looks.all.count == 1)
    controller.send(.settings(.forgetOpened(studio.choiceID)))
    await untilObserved { controller.stage?.visit.shown == nil }
    #expect(controller.state.front == .list)
    #expect(controller.state.selected == .mac("Work.local"))
    await eventually { looks.all.count == 2 }
  }
}
