import EchoFront
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Foundation
import SwiftUI
import Synchronization
import Testing

@testable import EchoLink
@testable import EchoMobile

@MainActor
struct MobileControllerScanTests {
  private struct Dialled: Equatable {
    let address: String
    let key: KeyHash?
  }

  private let suite: TestDefaults
  // The waits, which pass only as a test moves it.
  private let clock = ManualClock()
  private let studioKey = KeyHash.sample("Studio")
  private let dials = Recorder<Dialled>()

  private var studio: PairedMac {
    PairedMac(name: "Studio", address: "studio.local", key: studioKey, mayConnectHere: false)
  }

  init() throws {
    suite = try TestDefaults()
  }

  // A window whose scene is active and whose paired Macs are read, on a device that can scan; every dial is
  // recorded, and finds `link`, or nobody.
  private func window(
    paired: [PairedMac] = [],
    camera: ScanCamera = .test(),
    hold: Duration = .zero,
    link: EchoLink.Link? = nil
  ) async throws -> (MobileController, PairedMacsStore) {
    let identity = Identity.sample("iPad")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    for mac in paired {
      try await store.remember(mac)
    }
    var seams = MobileSeams.test(
      clock: clock,
      dial: { [dials] address, name, _, key, _ async throws(LinkError) in
        dials.record(Dialled(address: address, key: key))
        guard let link else {
          throw .unreachable(name)
        }
        return link
      },
      camera: camera
    )
    seams.scanHold = hold
    let controller = MobileController(
      device: .success(ThisDevice(identity: identity, store: store)),
      kind: .iPhone,
      search: MacSearch(nearby: Nearby(macs: { [] }), tailnet: Tailnet(macs: { [] })),
      preferences: MobilePreferences(suite.defaults, kind: .iPhone),
      seams: seams
    )
    controller.enter(.active)
    await eventually { controller.state.stage != .ground && controller.state.home.everyMac.count == paired.count }
    return (controller, store)
  }

  // The window with the scan sheet up.
  private func scanning(
    paired: [PairedMac] = [],
    hold: Duration = .zero,
    link: EchoLink.Link? = nil
  ) async throws -> (MobileController, PairedMacsStore) {
    let (controller, store) = try await window(paired: paired, hold: hold, link: link)
    controller.send(.scan(.open))
    await eventually { controller.state.scan != nil }
    return (controller, store)
  }

  private func read(_ text: String) -> MobileEvent {
    .scan(.read(CodeText(text)))
  }

  @Test("Scan asks for the camera the first time, and the sheet goes up with its camera running once it is allowed")
  func asksOnTheTap() async throws {
    let (controller, _) = try await window(camera: .test(.notAsked, answer: .allowed))
    #expect(controller.state.scan == nil)
    #expect(!controller.cameraRuns)
    controller.send(.scan(.open))
    await eventually { controller.state.scan != nil }
    #expect(controller.cameraRuns)
  }

  @Test("a person who says no to the camera gets no sheet, and the page says where to turn the camera on")
  func deniedOnTheTap() async throws {
    let (controller, _) = try await window(camera: .test(.notAsked, answer: .denied))
    controller.send(.scan(.open))
    await eventually {
      guard case .add(let page) = controller.state.stage else {
        return false
      }
      return page.scan?.note == MobileWords.cameraDenied
    }
    #expect(controller.state.scan == nil)
    #expect(!controller.cameraRuns)
  }

  // What stands in Scan's place on the page for adding a Mac, if anything does.
  private func scanNote(_ controller: MobileController) -> String? {
    guard case .add(let page) = controller.state.stage else {
      return nil
    }
    return page.scan?.note
  }

  @Test("a camera that is allowed but can't scan opens no sheet, and the page says so with the other ways to add a Mac")
  func allowedButUnavailable() async throws {
    let (controller, _) = try await window(camera: .test(starts: false))
    controller.send(.scan(.open))
    await eventually { scanNote(controller) == MobileWords.cameraUnavailable }
    #expect(controller.state.scan == nil)
  }

  @Test("a camera that still can't scan isn't offered again as the scene comes back")
  func stillUnavailable() async throws {
    let (controller, _) = try await window(camera: .test(starts: false))
    controller.send(.scan(.open))
    await eventually { scanNote(controller) == MobileWords.cameraUnavailable }
    controller.enter(.inactive)
    controller.enter(.active)
    #expect(scanNote(controller) == MobileWords.cameraUnavailable)
  }

  @Test("a scanner that stopped being able to start while Echo was away isn't offered as it comes back")
  func unavailableWhileAway() async throws {
    let starts = Mutex(true)
    let camera = ScanCamera(
      isSupported: { true },
      isAvailable: { starts.withLock { $0 } },
      access: { .allowed },
      ask: {}
    )
    let (controller, _) = try await window(camera: camera)
    #expect(scanNote(controller) == nil)
    controller.enter(.background)
    starts.withLock { $0 = false }
    controller.enter(.active)
    #expect(scanNote(controller) == MobileWords.cameraUnavailable)
  }

  @Test("a camera that fails with the sheet up closes it and says so on the page, and Scan is back once the scene is")
  func cameraFails() async throws {
    let (controller, _) = try await scanning()
    controller.send(.scan(.failed))
    #expect(controller.state.scan == nil)
    #expect(!controller.cameraRuns)
    #expect(scanNote(controller) == MobileWords.cameraUnavailable)
    controller.enter(.inactive)
    controller.enter(.active)
    #expect(scanNote(controller) == nil)
  }

  @Test("a read that isn't an Echo code dials nothing, says so for a moment, and leaves the scanner open")
  func notEcho() async throws {
    let (controller, _) = try await scanning()
    controller.send(read("https://echotail.net/pair"))
    #expect(controller.state.scan?.under == .note(MobileWords.notEchoCode))
    #expect(controller.cameraRuns)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: Motion.scanNote)
    await eventually { controller.state.scan?.under == .aim(MobileWords.scanAim(.iPhone)) }
    #expect(controller.stage?.visit.shown == nil)
    #expect(dials.all.isEmpty)
  }

  @Test("a code naming a host or a route a dial may not go to is refused before any dial, and nothing is remembered")
  func refusedBeforeAnyDial() async throws {
    let (controller, store) = try await scanning()
    let outside: [UInt8] = [1, TailnetRoute.Kind.ipv4.rawValue, 8, 8, 8, 8]
    controller.send(read(ForgedCode.line(for: studioKey, host: "example.com")))
    controller.send(read(ForgedCode.line(for: studioKey, host: "studio.local", route: outside)))
    await settle()
    #expect(controller.state.scan?.under == .note(MobileWords.notEchoCode))
    #expect(controller.stage?.visit.shown == nil)
    #expect(dials.all.isEmpty)
    #expect(await store.macs.isEmpty)
  }

  @Test("a code for another key than the Mac paired at its host offers Close alone, nothing dialled or remembered")
  func otherKey() async throws {
    let (controller, store) = try await scanning(paired: [studio])
    controller.send(read(Invite.sample(for: .sample("someone else"), host: "Studio.local").text))
    await eventually { controller.stage?.visit.shown?.ended == true }
    // Nothing goes on from here: the paired Mac is the person's to forget first.
    let message = controller.stage?.visit.shown?.chrome.message
    #expect(message?.action?.event == .close)
    #expect(message?.secondary == nil)
    controller.send(.main(.viewer(.pairAgain)))
    await settle()
    #expect(controller.state.selected == .mac("studio.local"))
    #expect(dials.all.isEmpty)
    #expect(await store.macs == [studio])
  }

  @Test(
    "the camera stops the moment a read is taken, the sheet staying to wait on its Mac, as the sheet is put away, and as the scene leaves the front"
  )
  func cameraStops() async throws {
    let (controller, _) = try await scanning()
    for phase in [ScenePhase.inactive, .background] {
      controller.enter(phase)
      #expect(!controller.cameraRuns)
      controller.enter(.active)
      #expect(controller.cameraRuns)
    }
    controller.send(.scan(.cancel))
    #expect(!controller.cameraRuns)
    #expect(controller.state.scan == nil)
    controller.send(.scan(.open))
    await eventually { controller.cameraRuns }
    controller.send(read(Invite.sample(for: studioKey).text))
    #expect(!controller.cameraRuns)
    #expect(controller.state.scan?.wait != nil)
  }

  @Test("other ways to add a Mac, under the camera, puts the sheet away and opens the page for adding a Mac")
  func otherWays() async throws {
    let (controller, _) = try await window(paired: [studio])
    controller.send(.main(.select(.mac("studio.local"))))
    controller.send(.goBack)
    controller.send(.scan(.open))
    await eventually { controller.state.scan != nil }
    #expect(controller.state.scan?.otherWays == "Other ways to add a Mac")
    controller.send(.scan(.otherWays))
    #expect(controller.state.scan == nil)
    #expect(!controller.cameraRuns)
    #expect(controller.state.selected == .add)
    #expect(controller.state.front == .page)
  }

  @Test("a code read once the sheet is down opens nothing")
  func lateRead() async throws {
    let (controller, _) = try await scanning()
    controller.send(.scan(.cancel))
    controller.send(read(Invite.sample(for: studioKey).text))
    await settle()
    #expect(controller.stage?.visit.shown == nil)
    #expect(dials.all.isEmpty)
  }

  @Test("a code read while the scene isn't active opens nothing, and the sheet stays for when it is again")
  func readWhileInactive() async throws {
    let (controller, _) = try await scanning()
    controller.enter(.inactive)
    controller.send(read(Invite.sample(for: studioKey).text))
    await settle()
    #expect(controller.state.scan != nil)
    #expect(controller.stage?.visit.shown == nil)
    #expect(dials.all.isEmpty)
  }

  @Test(
    "Settings and Help's gestures, asked for while the scan sheet is up, put it away first: one sheet at a time",
    arguments: [MobileEvent.openSettings, .showGestures, .customizeKeys]
  )
  func givesWay(to event: MobileEvent) async throws {
    let (controller, _) = try await scanning()
    controller.send(event)
    #expect(controller.state.scan == nil)
    #expect(!controller.cameraRuns)
    #expect(controller.state.settings != nil || controller.state.gestures != nil)
  }

  @Test("a new Mac's code is dialled with its key pinned, pairs by the code, and waits for Allow where it was scanned")
  func pairsByCode() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    defer { close() }
    let (controller, _) = try await scanning(link: viewer)
    controller.send(read(Invite.sample(for: studioKey).text))
    #expect(controller.state.scanReads == 1)
    try #require(await host.saysHello())
    try await host.control.send(.welcome(Welcome(name: "Studio", paired: false)))
    guard case .pairInvite = try await host.control.receive() else {
      Issue.record("no proof of the code came")
      return
    }
    await eventually { controller.stage?.visit.shown?.chrome.message?.isBusy == false }
    let message = try #require(controller.stage?.visit.shown?.chrome.message)
    #expect(message.code == nil)
    #expect(controller.state.stage == .message(message))
    #expect(controller.state.selected == .add)
    #expect(dials.all == [Dialled(address: "studio.local", key: studioKey)])
  }

  @Test("a scan's visit cancelled before its Mac lets this device in comes back to the page for adding a Mac")
  func cancelLandsOnAdd() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    defer { close() }
    let work = PairedMac(name: "Work", address: "work.local", key: .sample("Work"), mayConnectHere: false)
    let (controller, _) = try await scanning(paired: [work], link: viewer)
    controller.send(read(Invite.sample(for: studioKey).text))
    try #require(await host.saysHello())
    controller.send(.main(.viewer(.leave)))
    #expect(controller.stage?.visit.shown == nil)
    #expect(controller.state.front == .page)
    #expect(controller.state.selected == .add)
  }

  @Test(
    "after a read the sheet waits where the person scanned, says to click Allow once the Mac asks, and gives way as the Mac lets this device in"
  )
  func waitsOnTheSheet() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    defer { close() }
    let (controller, _) = try await scanning(link: viewer)
    controller.send(read(Invite.sample(for: studioKey).text))
    #expect(controller.state.scan?.wait?.scanned == "Scanned Studio")
    #expect(controller.state.scan?.wait?.title == "Connecting to Studio…")
    try #require(await host.saysHello())
    try await host.control.send(.welcome(Welcome(name: "Studio", paired: false)))
    guard case .pairInvite = try await host.control.receive() else {
      Issue.record("no proof of the code came")
      return
    }
    await eventually { controller.state.scan?.wait?.title == "Click Allow on Studio" }
    try await host.control.send(.pairResult(PairResult(allowed: true)))
    await eventually { controller.stage?.visit.shown?.letIn == true }
    await eventually { controller.state.scan == nil }
  }

  @Test("Cancel on the waiting sheet withdraws the request and comes back to the page for adding a Mac")
  func cancelWithdraws() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    defer { close() }
    let work = PairedMac(name: "Work", address: "work.local", key: .sample("Work"), mayConnectHere: false)
    let (controller, _) = try await scanning(paired: [work], link: viewer)
    controller.send(read(Invite.sample(for: studioKey).text))
    try #require(await host.saysHello())
    controller.send(.scan(.cancel))
    #expect(controller.state.scan == nil)
    #expect(controller.stage?.visit.shown == nil)
    #expect(controller.state.front == .page)
    #expect(controller.state.selected == .add)
  }

  @Test("an ending closes the waiting sheet and shows on the page")
  func endingClosesSheet() async throws {
    let (controller, _) = try await scanning()
    controller.send(read(Invite.sample(for: studioKey).text))
    #expect(controller.state.scan?.wait != nil)
    await eventually { controller.stage?.visit.shown?.ended == true }
    await eventually { controller.state.scan == nil }
    let message = try #require(controller.stage?.visit.shown?.chrome.message)
    #expect(controller.state.stage == .message(message))
  }

  // Studio is paired and open, let in; the person went back, and scans.
  private func scanningOverVisit() async throws -> (MobileController, @Sendable () -> Void) {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    let (controller, _) = try await window(paired: [studio], link: viewer)
    controller.send(.main(.select(.mac("studio.local"))))
    controller.send(.main(.open(id: "studio.local")))
    try await host.letIn()
    // The window takes in that the Mac let this device in a turn after the visit says so, and leaving lands by it.
    await eventually { controller.letIn }
    controller.send(.goBack)
    controller.send(.main(.select(.add)))
    controller.send(.scan(.open))
    await eventually { controller.state.scan != nil }
    return (controller, close)
  }

  @Test(
    "the code of the Mac already open shows its visit and puts the sheet away, and the sheet's Cancel never ends it"
  )
  func codeOfTheOpenMac() async throws {
    let (controller, close) = try await scanningOverVisit()
    defer { close() }
    let serial = controller.stage?.visit.shown?.serial
    controller.send(read(Invite.sample(for: studioKey, host: "office.local").text))
    #expect(controller.state.scan == nil)
    #expect(controller.stage?.visit.shown?.serial == serial)
    controller.send(.scan(.cancel))
    #expect(controller.stage?.visit.shown?.letIn == true)
  }

  @Test("Disconnect still lands on the home after the open Mac's code was scanned, or its address typed")
  func openMacAskedAgainKeepsItsLanding() async throws {
    let (controller, close) = try await scanningOverVisit()
    defer { close() }
    controller.send(read(Invite.sample(for: studioKey, host: "office.local").text))
    controller.send(.goBack)
    controller.send(.main(.select(.add)))
    controller.send(.typed("studio.local"))
    controller.send(.pairTyped)
    controller.send(.main(.viewer(.leave)))
    #expect(controller.stage?.visit.shown == nil)
    #expect(controller.state.front == .list)
  }

  @Test("the sheet's Cancel leaves a scan's visit only before its Mac lets this device in")
  func cancelAfterLetInLeavesNothing() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    defer { close() }
    let (controller, _) = try await scanning(paired: [studio], link: viewer)
    controller.send(read(Invite.sample(for: studioKey, host: "office.local").text))
    try await host.welcome()
    await eventually { controller.stage?.visit.shown?.letIn == true }
    controller.send(.scan(.cancel))
    #expect(controller.stage?.visit.shown?.letIn == true)
  }

  @Test("a paired Mac's code opens that Mac, its row chosen, expecting the key it was paired with")
  func opensPaired() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    defer { close() }
    let (controller, _) = try await scanning(paired: [studio], link: viewer)
    controller.send(read(Invite.sample(for: studioKey, host: "office.local").text))
    try await host.welcome()
    await eventually { controller.stage?.visit.shown?.letIn == true }
    #expect(controller.state.selected == .mac("studio.local"))
    #expect(dials.all == [Dialled(address: "studio.local", key: studioKey)])
  }

  @Test("Scan Again leaves the visit that ended and opens the scanner")
  func scanAgain() async throws {
    let (controller, _) = try await scanning()
    controller.send(read(Invite.sample(for: studioKey).text))
    await eventually { controller.stage?.visit.shown?.ended == true }
    await eventually { controller.state.scan == nil }
    controller.send(.main(.viewer(.scanAgain)))
    #expect(controller.stage?.visit.shown == nil)
    await eventually { controller.state.scan != nil }
  }

  @Test("a read held by a debug launch keeps the sheet waiting and dials only once its hold is over")
  func held() async throws {
    let (controller, _) = try await scanning(hold: .seconds(70))
    controller.send(read(Invite.sample(for: studioKey).text))
    #expect(controller.state.scan?.wait?.detail == nil)
    await eventually { clock.sleeping == 1 }
    #expect(dials.all.isEmpty)
    clock.advance(by: .seconds(70))
    await eventually { dials.all.count == 1 }
  }
}
