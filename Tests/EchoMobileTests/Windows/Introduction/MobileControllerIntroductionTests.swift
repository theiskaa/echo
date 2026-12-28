import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoFront
@testable import EchoLink
@testable import EchoMobile

// A wait for what never comes is cancelled at the time limit, which fails the test that waited.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct MobileControllerIntroductionTests {
  private let choices = PreferenceStore.inMemory()
  // The waits, which pass only as a test moves it.
  private let clock = ManualClock()
  // One look begun each.
  private let looks = AsyncStream<Void>.makeStream()
  private let looked = Recorder<Int>()
  private let studio = PairedMac(
    name: "Studio",
    address: "Studio.local",
    key: KeyHash.sample("Studio"),
    mayConnectHere: false
  )

  // A device whose window hasn't been in front yet. A look finds `nearby`, sharing, each with a key of its own, its
  // browse going as `browse` says, and the first goes on until it is stopped where it `stalls`. It has no camera but
  // the one given.
  private func controller(
    paired: [PairedMac] = [],
    kept: String? = nil,
    keeping: ListKeeping = .unsaved(),
    nearby: [FoundMac] = [],
    browse: @escaping @Sendable () -> NearbyLook.Browse = { .underWay(after: .zero) },
    stalls: Bool = false,
    camera: ScanCamera = .none,
    dial: @escaping ViewerSession.Dial = { _, _, _, _, _ in throw .closed }
  ) async throws -> MobileController {
    let identity = Identity.sample("iPhone")
    let store = PairedMacsStore(keeping: keeping, seal: identity.seal)
    for mac in paired {
      try await store.remember(mac)
    }
    if let kept {
      choices.set(kept, forKey: "introduction")
    }
    return MobileController(
      device: .success(ThisDevice(identity: identity, store: store)),
      kind: .iPhone,
      search: MacSearch(
        nearby: Nearby { [looks, looked] in
          looked.record(1)
          looks.continuation.yield()
          if stalls, looked.all.count == 1 {
            let never = ManualClock()
            try? await never.sleep(for: .seconds(1))
          }
          return NearbyLook(macs: nearby, browse: browse())
        },
        tailnet: Tailnet(macs: { [] }),
        ask: { [studio] address, _, _ in
          .sharing(address == studio.address ? studio.key : .sample(address))
        }
      ),
      preferences: MobilePreferences(choices, kind: .iPhone),
      seams: .test(clock: clock, dial: dial, camera: camera)
    )
  }

  // The window in front, on the page the introduction was left at.
  private func onPage(_ controller: MobileController) async {
    controller.enter(.active)
    await untilObserved { controller.state.introduction != nil }
  }

  private func nextLook() async {
    var next = looks.stream.makeAsyncIterator()
    await next.next()
  }

  @Test("nothing is looked for before the last page, then its own looks come 450 ms after it and 3 s after each other")
  func looksOnlyOnTheLastPage() async throws {
    let controller = try await controller()
    // Asked for before the first read, so the page shows only once that look was held back.
    controller.send(.main(.lookAgain))
    await onPage(controller)
    #expect(controller.state.introduction?.frame.step == .welcome)
    controller.send(.main(.introduction(.next)))
    #expect(controller.state.introduction?.frame.step == .find)
    await clock.until(asleep: .milliseconds(450))
    #expect(looked.all.isEmpty)
    clock.advance(by: .milliseconds(450))
    await nextLook()
    await untilObserved { controller.search.lastLook != nil }
    await clock.until(asleep: .seconds(3))
    #expect(looked.all.count == 1)
    clock.advance(by: .seconds(3))
    await nextLook()
    #expect(looked.all.count == 2)
  }

  @Test("a Mac found ends the page's own looks, and Look Again looks once more")
  func foundEndsTheLooks() async throws {
    let controller = try await controller(
      kept: "find",
      nearby: [FoundMac(name: "Studio", address: "Studio.local", online: nil)]
    )
    await onPage(controller)
    await clock.until(asleep: .milliseconds(450))
    clock.advance(by: .milliseconds(450))
    await nextLook()
    await untilObserved { controller.state.introduction?.frame.title == MobileIntroductionWords.found(1) }
    await untilObserved { !controller.search.isLooking }
    controller.send(.main(.lookAgain))
    await nextLook()
    await untilObserved { !controller.search.isLooking }
    await MainActor.turn()
    #expect(looked.all.count == 2)
    #expect(controller.lookWait == nil)
  }

  @Test("Other Ways to Add a Device on the last page opens the home's sheet with every way, and it turns to the camera")
  func otherWays() async throws {
    let asked = Recorder<Int>()
    var camera = ScanCamera.test(.notAsked)
    camera.ask = { [ask = camera.ask] in
      asked.record(1)
      await ask()
    }
    let controller = try await controller(kept: "find", camera: camera)
    await onPage(controller)
    controller.send(.main(.introduction(.otherWays)))
    #expect(controller.state.scan?.showsOtherWays == true)
    #expect(controller.state.scan?.page.scan == AddMacScanState(scan: "Scan its code", note: nil, openSettings: nil))
    #expect(controller.state.introduction?.frame.step == .find)
    await MainActor.turn()
    #expect(asked.all.isEmpty)
    controller.send(.scan(.open))
    #expect(controller.state.scan != nil)
    await untilObserved { controller.state.scan?.camera == true }
    #expect(asked.all.count == 1)
    #expect(controller.state.introduction?.frame.step == .find)
  }

  @Test("Not Now on the welcome is followed by one look, and no page comes back at the next launch")
  func looksOnceSkipped() async throws {
    let controller = try await controller()
    await onPage(controller)
    controller.send(.main(.introduction(.skip)))
    #expect(controller.state.introduction == nil)
    await nextLook()
    await untilObserved { controller.search.lastLook != nil }
    #expect(looked.all.count == 1)
    #expect(clock.sleeping == 0)
    #expect(MobilePreferences(choices, kind: .iPhone).introduction.standing == .skipped)
  }

  @Test("someone with a Mac paired before there was an introduction never sees a page, and Echo looks as it did")
  func neverForAnOldUser() async throws {
    let controller = try await controller(paired: [studio])
    var pages = 0
    let watching = follow {
      controller.state.introduction
    } apply: { page in
      pages += page == nil ? 0 : 1
    }
    defer { watching.stop() }
    controller.enter(.active)
    await nextLook()
    await untilObserved { controller.search.lastLook != nil }
    #expect(pages == 0)
    #expect(looked.all.count == 1)
    #expect(MobilePreferences(choices, kind: .iPhone).introduction.standing == .done)
  }

  @Test("with a paired list that can't be read no page shows, nothing is kept of it, and Echo still looks")
  func looksWithAnUnreadableList() async throws {
    let controller = try await controller(keeping: ListKeeping(read: { .unreadable }, write: { _ in }))
    controller.enter(.active)
    await nextLook()
    #expect(controller.state.introduction == nil)
    #expect(controller.state.stage == .welcome)
    #expect(MobilePreferences(choices, kind: .iPhone).introduction.standing == .reading)
  }

  @Test("with no key to pair with the window says so, with no page over it, and the page left at stays for next time")
  func noKey() {
    choices.set("find", forKey: "introduction")
    let controller = MobileController(
      device: .failure(.closed),
      kind: .iPhone,
      search: MacSearch(nearby: Nearby { [] }, tailnet: Tailnet(macs: { [] })),
      preferences: MobilePreferences(choices, kind: .iPhone),
      seams: .test(clock: clock, dial: { _, _, _, _, _ async throws(LinkError) in throw .closed })
    )
    controller.enter(.active)
    #expect(controller.state.introduction == nil)
    #expect(!controller.menu.introducing)
    #expect(MobilePreferences(choices, kind: .iPhone).introduction.step == .find)
  }

  @Test("Echo in front again on the last page stops the look under way, which never hears Local Network's answer")
  func lookStopsAsEchoComesBack() async throws {
    let controller = try await controller(kept: "find", stalls: true)
    await onPage(controller)
    await clock.until(asleep: .milliseconds(450))
    clock.advance(by: .milliseconds(450))
    await nextLook()
    #expect(controller.search.isLooking)
    controller.enter(.inactive)
    controller.enter(.active)
    #expect(!controller.search.isLooking)
    await clock.until(asleep: .milliseconds(450))
    clock.advance(by: .milliseconds(450))
    await nextLook()
    #expect(looked.all.count == 2)
  }

  @Test("a launch's first look held with Echo in front all the while gives way to one that says Local Network is off")
  func heldLookGivesWay() async throws {
    let controller = try await controller(kept: "find", browse: { .refused }, stalls: true)
    await onPage(controller)
    for wait in [IntroductionLook.first, IntroductionLook.held, IntroductionLook.first] {
      await clock.until(asleep: wait)
      clock.advance(by: wait)
    }
    await untilObserved { controller.state.introduction?.frame.title == IntroductionWords.cantLook }
    #expect(looked.all.count == 2)
  }

  @Test("a Mac nobody answers at as it is opened leaves the page, which looks for it again though it lists another")
  func nobodyThere() async throws {
    let controller = try await controller(
      kept: "find",
      nearby: ["Studio", "Office"].map { FoundMac(name: $0, address: "\($0).local", online: nil) }
    )
    await onPage(controller)
    await clock.until(asleep: .milliseconds(450))
    clock.advance(by: .milliseconds(450))
    await untilObserved { controller.search.lastLook != nil }
    controller.send(.main(.open(id: "Studio.local")))
    await untilObserved { controller.stage?.visit.shown?.unanswered == true }
    controller.send(.main(.viewer(.leave)))
    guard case .found(let macs, _, _, _, _) = controller.state.introduction?.body else {
      Issue.record("Office left the page with Studio")
      return
    }
    #expect(macs.map(\.id) == ["Office.local"])
    await clock.until(asleep: .seconds(3))
  }

  @Test("the page of a Mac Local Network hid blames it until Echo is back in front and a look finds it on again")
  func localNetworkTurnedOn() async throws {
    let isOff = Mutex(true)
    let controller = try await controller(
      kept: "find",
      browse: { isOff.withLock(\.self) ? .refused : .underWay(after: .zero) },
      dial: { _, name, _, _, _ async throws(LinkError) in throw .unreachable(name) }
    )
    await onPage(controller)
    controller.send(.main(.lookAgain))
    await untilObserved { controller.search.localNetworkOff }
    controller.send(.typed("studio.local"))
    controller.send(.pairTyped)
    await untilObserved { controller.state.introduction?.frame.line == MobileWords.localNetworkOff }
    isOff.withLock { $0 = false }
    controller.enter(.inactive)
    controller.enter(.active)
    await clock.until(asleep: .milliseconds(450))
    clock.advance(by: .milliseconds(450))
    await untilObserved { controller.state.introduction?.frame.main?.event == .viewer(.again) }
    #expect(controller.state.introduction?.frame.line == ViewerWords.typedCantReach)
  }

  @Test("Echo back in front with the sheet over the last page looks once, and finds Local Network turned on there")
  func sheetLooksOnceBack() async throws {
    let isOff = Mutex(true)
    let controller = try await controller(
      kept: "find",
      browse: { isOff.withLock(\.self) ? .refused : .underWay(after: .zero) }
    )
    await onPage(controller)
    controller.send(.main(.introduction(.otherWays)))
    await untilObserved { controller.state.scan?.page.localNetwork != nil && !controller.search.isLooking }
    let looks = looked.all.count
    isOff.withLock { $0 = false }
    controller.enter(.inactive)
    controller.enter(.active)
    await untilObserved { controller.state.scan?.page.localNetwork == nil }
    #expect(looked.all.count == looks + 1)
  }

  @Test("Back from the last page stops the look under way, and no other comes on the welcome")
  func backStopsTheLook() async throws {
    let controller = try await controller(kept: "find", stalls: true)
    await onPage(controller)
    await clock.until(asleep: .milliseconds(450))
    clock.advance(by: .milliseconds(450))
    await nextLook()
    #expect(controller.search.isLooking)
    controller.send(.main(.introduction(.back)))
    #expect(!controller.search.isLooking)
    #expect(controller.state.introduction?.frame.step == .welcome)
    await MainActor.turn()
    #expect(controller.lookWait == nil)
  }

  @Test(
    "what is over the last page, as Settings or the splash, holds the page's next look until it is gone",
    arguments: [false, true]
  )
  func coverHoldsTheLook(bySplash: Bool) async throws {
    let controller = try await controller(kept: "find")
    await onPage(controller)
    let cover = { (isUp: Bool) in
      if bySplash {
        controller.isUnderSplash = isUp
      } else {
        controller.send(isUp ? .openSettings : .closeSettings)
      }
    }
    await clock.until(asleep: .milliseconds(450))
    cover(true)
    await eventually { clock.sleeping == 0 }
    cover(false)
    await clock.until(asleep: .milliseconds(450))
    #expect(looked.all.isEmpty)
  }

  // Studio was found on the last page and opened there; it hasn't let this device in.
  private func opening() async throws -> (MobileController, Link, @Sendable () -> Void) {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: studio.key)
    let controller = try await controller(
      kept: "find",
      nearby: [FoundMac(name: "Studio", address: "Studio.local", online: nil)],
      dial: { _, _, _, _, _ in viewer }
    )
    await onPage(controller)
    controller.send(.main(.lookAgain))
    await untilObserved { !controller.search.directory.listed.isEmpty }
    controller.send(.main(.open(id: "Studio.local")))
    return (controller, host, close)
  }

  // Studio, opened on the last page, let this device in once the codes matched; its picture hasn't come.
  private func pairing() async throws -> (MobileController, Link, @Sendable () -> Void) {
    let (controller, host, close) = try await opening()
    try await host.pairByHand()
    await controller.matchCodes()
    try await host.control.send(.pairResult(PairResult(allowed: true)))
    // The window takes in that the Mac let this device in a turn after the visit says so, and leaving goes by it.
    await eventually { controller.letIn }
    #expect(controller.state.introduction?.frame.step == .find)
    return (controller, host, close)
  }

  @Test("Disconnect once the Mac let this device in, before its picture, ends it with no page in between")
  func leavingOnceLetIn() async throws {
    let (controller, _, close) = try await pairing()
    defer { close() }
    controller.send(.main(.viewer(.leave)))
    #expect(controller.state.introduction == nil)
    #expect(controller.state.front == .list)
    await untilObserved { controller.preferences.introduction.standing == .done }
  }

  @Test("the list of Macs is away under the page while a Mac is paired there, and beside the home once that is left")
  func listIsAwayUnderAVisit() async throws {
    let (controller, _, close) = try await pairing()
    defer { close() }
    #expect(controller.state.columns == .page)
    // The system says back how it laid the two out.
    controller.send(.columns(.page))
    controller.send(.main(.viewer(.leave)))
    #expect(controller.state.columns == .both)
  }

  @Test("a visit its Mac ends once it let this device in, before its picture, ends it too, and says why in its place")
  func endingOnceLetIn() async throws {
    let (controller, host, close) = try await pairing()
    defer { close() }
    try await host.control.send(.notice(.ended))
    await untilObserved { controller.preferences.introduction.standing == .done }
    #expect(controller.state.introduction == nil)
    #expect(controller.state.stage.note != nil)
  }

  @Test("Not Now after a pairing that went away with nobody looking leaves the home in front, with no Mac chosen")
  func notNowShowsTheHome() async throws {
    let (controller, _, close) = try await opening()
    defer { close() }
    controller.enter(.background)
    clock.advance(by: SceneRule.lasting + .seconds(1))
    controller.enter(.active)
    #expect(controller.stage?.visit.shown == nil)
    #expect(controller.state.front == .page)
    controller.send(.main(.introduction(.next)))
    #expect(controller.state.introduction == nil)
    #expect(controller.state.front == .list)
    #expect(controller.preferences.choice.chosen == nil)
  }

  @Test("a Mac paired on a page, and Echo quit before its picture, ends it at the next launch")
  func pairedThenQuit() async throws {
    let controller = try await controller(paired: [studio], kept: "find")
    controller.enter(.active)
    await untilObserved { controller.pairedRead }
    #expect(controller.state.introduction == nil)
    #expect(controller.preferences.introduction.standing == .done)
  }

  @Test("Actions and Gestures rest while a page shows, as they would open under it")
  func palettesRest() async throws {
    let controller = try await controller()
    await onPage(controller)
    #expect(controller.menu.introducing)
    controller.send(.openPalette)
    #expect(!controller.palette.isOpen)
    controller.send(.main(.introduction(.skip)))
    #expect(!controller.menu.introducing)
    controller.send(.openPalette)
    #expect(controller.palette.isOpen)
  }
}
