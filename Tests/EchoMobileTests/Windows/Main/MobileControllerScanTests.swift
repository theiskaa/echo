import EchoFront
import EchoFrontTestSupport
import EchoTestClock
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

  private let choices = PreferenceStore.inMemory()
  // The waits, which pass only as a test moves it.
  private let clock = ManualClock()
  private let studioKey = KeyHash.sample("Studio")
  private let dials = Recorder<Dialled>()
  // The haptics the window plays, on a device that plays them.
  private let heard = HapticsHeard()

  private var studio: PairedMac {
    PairedMac(name: "Studio", address: "studio.local", key: studioKey, mayConnectHere: false)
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
      playsHaptics: true,
      haptics: heard.player,
      camera: camera
    )
    seams.scanHold = hold
    let controller = MobileController(
      device: .success(ThisDevice(identity: identity, store: store)),
      kind: .iPhone,
      search: MacSearch(nearby: Nearby(macs: { [] }), tailnet: Tailnet(macs: { [] })),
      preferences: .introduced(choices, kind: .iPhone),
      seams: seams
    )
    controller.enter(.active)
    await eventually { controller.state.home.add != nil && controller.state.home.everyMac.count == paired.count }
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
    #expect(!controller.scan.cameraRuns)
    controller.send(.scan(.open))
    await eventually { controller.state.scan != nil }
    #expect(controller.scan.cameraRuns)
  }

  @Test("a sheet put away while the person is still asked about the camera doesn't go up once they answer")
  func putAwayWhileAsked() async throws {
    let (answers, answer) = AsyncStream<Void>.makeStream()
    let asked = Recorder<Bool>()
    let camera = ScanCamera(
      isSupported: { true },
      isAvailable: { true },
      access: { .notAsked },
      ask: {
        asked.record(true)
        for await _ in answers {
          break
        }
      }
    )
    let (controller, _) = try await window(camera: camera)
    controller.send(.scan(.open))
    await eventually { !asked.all.isEmpty }
    controller.send(.scan(.cancel))
    answer.yield()
    await settle()
    #expect(controller.state.scan == nil)
  }

  @Test("a sheet put away and asked for again while the person is still asked goes up only for the newer ask")
  func askedAgainWhileAsked() async throws {
    let waiting = Mutex<[CheckedContinuation<Void, Never>]>([])
    let camera = ScanCamera(
      isSupported: { true },
      isAvailable: { true },
      access: { .notAsked },
      ask: {
        await withCheckedContinuation { answer in
          waiting.withLock { $0.append(answer) }
        }
      }
    )
    let (controller, _) = try await window(camera: camera)
    controller.send(.scan(.open))
    await eventually { waiting.withLock { $0.count } == 1 }
    controller.send(.scan(.cancel))
    controller.send(.scan(.open))
    await eventually { waiting.withLock { $0.count } == 2 }
    waiting.withLock { $0[0].resume() }
    await settle()
    #expect(controller.state.scan == nil)
    waiting.withLock { $0[1].resume() }
    await eventually { controller.state.scan != nil }
  }

  @Test("a sheet put away before the person is asked about the camera never asks")
  func putAwayBeforeAsked() async throws {
    let asked = Recorder<Bool>()
    let camera = ScanCamera(
      isSupported: { true },
      isAvailable: { true },
      access: { .notAsked },
      ask: { asked.record(true) }
    )
    let (controller, _) = try await window(camera: camera)
    controller.send(.scan(.open))
    controller.send(.scan(.cancel))
    await settle()
    #expect(asked.all.isEmpty)
    #expect(controller.state.scan == nil)
  }

  @Test("a person who says no to the camera gets the sheet without it, saying where to turn the camera on")
  func deniedOnTheTap() async throws {
    let (controller, _) = try await window(camera: .test(.notAsked, answer: .denied))
    controller.send(.scan(.open))
    await eventually { controller.state.scan != nil }
    #expect(controller.state.scan?.camera == false)
    #expect(scanNote(controller) == MobileWords.cameraDenied)
    #expect(!controller.scan.cameraRuns)
  }

  // What stands in the camera's place in the sheet for adding a Mac, if anything does.
  private func scanNote(_ controller: MobileController) -> String? {
    controller.state.scan?.page.scan?.note
  }

  @Test("a camera that is allowed but can't scan opens the sheet without it, saying so over the other ways")
  func allowedButUnavailable() async throws {
    let (controller, _) = try await window(camera: .test(starts: false))
    controller.send(.scan(.open))
    await eventually { scanNote(controller) == MobileWords.cameraUnavailable }
    #expect(controller.state.scan?.camera == false)
  }

  @Test("a camera that still can't scan isn't offered again as the scene comes back")
  func stillUnavailable() async throws {
    let (controller, _) = try await window(camera: .test(starts: false))
    controller.send(.scan(.open))
    await eventually { scanNote(controller) == MobileWords.cameraUnavailable }
    controller.enter(.inactive)
    controller.enter(.active)
    #expect(scanNote(controller) == MobileWords.cameraUnavailable)
    #expect(controller.state.scan?.camera == false)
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
    controller.send(.scan(.open))
    await eventually { controller.state.scan?.camera == true }
    controller.enter(.background)
    starts.withLock { $0 = false }
    controller.enter(.active)
    #expect(scanNote(controller) == MobileWords.cameraUnavailable)
    #expect(controller.state.scan?.camera == false)
  }

  @Test("a camera that fails with the sheet up stops it there and says so, and the camera is back once the scene is")
  func cameraFails() async throws {
    let (controller, _) = try await window()
    controller.send(.scan(.open))
    await eventually { controller.state.scan != nil }
    controller.send(.scan(.failed))
    #expect(controller.state.scan?.camera == false)
    #expect(!controller.scan.cameraRuns)
    #expect(scanNote(controller) == MobileWords.cameraUnavailable)
    controller.enter(.inactive)
    controller.enter(.active)
    #expect(scanNote(controller) == nil)
    #expect(controller.state.scan?.camera == true)
    #expect(controller.scan.cameraRuns)
  }

  @Test("a read that isn't an Echo code dials nothing, says so for a moment, and leaves the scanner open")
  func notEcho() async throws {
    let (controller, _) = try await scanning()
    controller.send(read("https://echotail.net/pair"))
    #expect(controller.state.scan?.note == MobileWords.notEchoCode)
    #expect(controller.scan.cameraRuns)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: Motion.scanNote)
    await eventually { controller.state.scan?.note == nil }
    #expect(controller.state.scan != nil)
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
    #expect(controller.state.scan?.note == MobileWords.notEchoCode)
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
      #expect(!controller.scan.cameraRuns)
      controller.enter(.active)
      #expect(controller.scan.cameraRuns)
    }
    controller.send(.scan(.cancel))
    #expect(!controller.scan.cameraRuns)
    #expect(controller.state.scan == nil)
    controller.send(.scan(.open))
    await eventually { controller.scan.cameraRuns }
    controller.send(read(Invite.sample(for: studioKey).text))
    #expect(!controller.scan.cameraRuns)
    #expect(controller.state.scan?.wait != nil)
  }

  @Test("other ways to add a Mac, on the home with no Mac, opens the sheet at its full height over the home")
  func otherWays() async throws {
    let (controller, _) = try await window()
    controller.send(.scan(.otherWays))
    await eventually { controller.state.scan != nil }
    #expect(controller.state.scan?.opensLarge == true)
    #expect(controller.state.scan?.camera == true)
    #expect(controller.state.scan?.title == "Add a Mac")
    #expect(controller.state.front == .list)
    #expect(controller.state.stage == .welcome)
    controller.send(.scan(.cancel))
    #expect(controller.state.scan == nil)
    #expect(!controller.scan.cameraRuns)
  }

  // The wait is cancelled at the time limit, which fails the test.
  @Test(
    "other ways to add a Mac never asks for the camera; the row there that scans does, and the camera joins them",
    .timeLimit(.minutes(1))
  )
  func otherWaysAskNothing() async throws {
    let (controller, _) = try await window(camera: .test(.notAsked, answer: .allowed))
    controller.send(.scan(.otherWays))
    let sheet = try #require(controller.state.scan)
    #expect(!sheet.camera && sheet.opensLarge)
    #expect(sheet.page.scan != nil && sheet.page.scan?.note == nil)
    #expect(controller.scan.facts.camera == .notAsked)
    controller.send(.scan(.open))
    await untilObserved { controller.scan.cameraRuns }
    #expect(controller.state.scan?.camera == true)
    #expect(controller.state.scan?.opensLarge == true)
  }

  @Test("Type Its Name Instead under the camera asks for the name's field each time it is chosen, until the sheet goes")
  func typeName() async throws {
    let (controller, _) = try await window()
    controller.send(.scan(.open))
    await eventually { controller.state.scan != nil }
    #expect(controller.state.scan?.typeName == "Type Its Name Instead")
    #expect(controller.state.scan?.nameAsks == 0)
    controller.send(.scan(.typeName))
    #expect(controller.state.scan?.nameAsks == 1)
    // Asked again, after the keyboard went or the sheet was let down to the camera, it rises and focuses again.
    controller.send(.scan(.typeName))
    #expect(controller.state.scan?.nameAsks == 2)
    controller.send(.scan(.cancel))
    controller.send(.scan(.open))
    await eventually { controller.state.scan != nil }
    #expect(controller.state.scan?.nameAsks == 0)
  }

  @Test("Scan opens the sheet at the camera's height, with every other way to add a Mac under the camera")
  func sheetHoldsTheAddPage() async throws {
    let (controller, _) = try await window(paired: [studio])
    controller.send(.typed("studio.example"))
    controller.send(.scan(.open))
    await eventually { controller.state.scan != nil }
    let sheet = try #require(controller.state.scan)
    #expect(!sheet.opensLarge)
    #expect(sheet.camera)
    #expect(sheet.page.typed == "studio.example")
    #expect(sheet.page.canPairTyped)
    #expect(sheet.page.link != nil)
    #expect(controller.scan.cameraRuns)
  }

  @Test("with the camera denied the sheet still opens, saying why in the camera's place, with Open Settings")
  func deniedSheet() async throws {
    let (controller, _) = try await window(camera: .test(.denied))
    controller.send(.scan(.open))
    await eventually { controller.state.scan != nil }
    let sheet = try #require(controller.state.scan)
    #expect(!sheet.camera)
    #expect(sheet.page.scan?.note != nil)
    #expect(sheet.page.scan?.openSettings != nil)
    #expect(!controller.scan.cameraRuns)
  }

  @Test("a Mac typed in the sheet puts it away for the visit, whose page shows the code, and its Cancel lands home")
  func typedGivesWay() async throws {
    let (controller, _) = try await window(hold: .seconds(60))
    controller.send(.scan(.open))
    await eventually { controller.state.scan != nil }
    controller.send(.typed("studio.example"))
    controller.send(.pairTyped)
    #expect(controller.state.scan == nil)
    #expect(!controller.scan.cameraRuns)
    #expect(controller.state.front == .page)
    #expect(controller.state.selected == .add)
    controller.send(.main(.viewer(.leave)))
    await eventually { controller.stage?.visit.shown == nil }
    #expect(controller.state.front == .list)
    #expect(controller.state.selected == nil)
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

  @Test("a code read as the person chooses to type the Mac's name opens nothing")
  func readAfterTypeName() async throws {
    let (controller, _) = try await scanning()
    controller.send(.scan(.typeName))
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
    arguments: [MobileEvent.openSettings, .deviceName, .showGestures, .customizeKeys]
  )
  func givesWay(to event: MobileEvent) async throws {
    let (controller, _) = try await scanning()
    controller.send(event)
    #expect(controller.state.scan == nil)
    #expect(!controller.scan.cameraRuns)
    #expect(controller.state.settings != nil || controller.state.gestures != nil)
  }

  @Test("a new Mac's code is dialled with its key pinned, pairs by the code, and waits for Allow where it was scanned")
  func pairsByCode() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    defer { close() }
    let (controller, _) = try await scanning(link: viewer)
    controller.send(read(Invite.sample(for: studioKey).text))
    #expect(heard.played == [.success])
    try #require(await host.saysHello())
    try await host.control.send(.welcome(Welcome(name: "Studio", paired: false)))
    guard case .pairInvite = try await host.control.receive() else {
      Issue.record("no proof of the code came")
      return
    }
    await eventually { controller.stage?.visit.shown?.chrome.message?.isBusy == false }
    let message = try #require(controller.stage?.visit.shown?.chrome.message)
    #expect(message.code == nil)
    #expect(controller.state.stage == .message(message.asPage.message))
    #expect(controller.state.selected == .add)
    #expect(dials.all == [Dialled(address: "studio.local", key: studioKey)])
  }

  @Test("a scan's visit cancelled before its Mac lets this device in comes back to the home")
  func cancelLandsHome() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    defer { close() }
    let work = PairedMac(name: "Work", address: "work.local", key: .sample("Work"), mayConnectHere: false)
    let (controller, _) = try await scanning(paired: [work], link: viewer)
    controller.send(read(Invite.sample(for: studioKey).text))
    try #require(await host.saysHello())
    controller.send(.main(.viewer(.leave)))
    #expect(controller.stage?.visit.shown == nil)
    #expect(controller.state.front == .list)
    #expect(controller.state.selected != .add)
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

  @Test("Cancel on the waiting sheet withdraws the request and comes back to the home")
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
    #expect(controller.state.front == .list)
    #expect(controller.state.selected != .add)
  }

  @Test("an ending closes the waiting sheet and shows on the page")
  func endingClosesSheet() async throws {
    let (controller, _) = try await scanning()
    controller.send(read(Invite.sample(for: studioKey).text))
    #expect(controller.state.scan?.wait != nil)
    await eventually { controller.stage?.visit.shown?.ended == true }
    await eventually { controller.state.scan == nil }
    let message = try #require(controller.stage?.visit.shown?.chrome.message)
    #expect(controller.state.stage == .message(message.asPage.message))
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

  @Test(
    "a paired Mac's code opens that Mac, its row chosen, dialled first at the name the code gives, as after a rename"
  )
  func opensPaired() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    defer { close() }
    let (controller, _) = try await scanning(paired: [studio], link: viewer)
    controller.send(read(Invite.sample(for: studioKey, host: "office.local").text))
    try await host.welcome()
    await eventually { controller.stage?.visit.shown?.letIn == true }
    #expect(controller.state.selected == .mac("studio.local"))
    #expect(dials.all.first == Dialled(address: "office.local", key: studioKey))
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
