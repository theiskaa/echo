import CoreGraphics
import EchoFrontTestSupport
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Synchronization
import Testing

@testable import EchoFront
@testable import EchoLink
@testable import EchoMobile

/// What the page shows as it slides in over the home and away from it, and what is in front as the window's width
/// changes.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct MobileControllerPageTests {
  private let choices = PreferenceStore.inMemory()
  private let studio = PairedMac(name: "Studio", address: "Studio.local", key: .sample("Studio"), mayConnectHere: false)

  // A window over Studio, paired, listed and asked by a look that ended, reached over `link`, or as `dial` says.
  private func window(over link: EchoLink.Link) async throws -> MobileController {
    try await window { _, _, _, _, _ in link }
  }

  private func window(dial: @escaping ViewerSession.Dial) async throws -> MobileController {
    let identity = Identity.sample("iPhone")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(studio)
    let controller = MobileController(
      device: .success(ThisDevice(identity: identity, store: store)),
      kind: .iPhone,
      search: MacSearch(nearby: Nearby { [] }, tailnet: Tailnet(macs: { [] }), ask: { _, _, _ in .noAnswer }),
      preferences: MobilePreferences(choices, kind: .iPhone),
      seams: .test(clock: ManualClock(), dial: dial)
    )
    controller.enter(.active)
    await untilObserved { controller.state.home.everyMac.count == 1 && !controller.search.isLooking }
    return controller
  }

  private func isMacPage(_ stage: MobileStageState) -> Bool {
    if case .mac = stage {
      return true
    }
    return false
  }

  @Test("a Mac opened from its row comes connecting from the first, never as its page; on its page that stays a moment")
  func opensConnecting() async throws {
    let (link, _, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: studio.key)
    defer { close() }
    let controller = try await window(over: link)
    controller.send(.main(.open(id: "Studio.local")))
    guard case .connecting = controller.state.stage else {
      Issue.record("the page didn't come connecting")
      return
    }
    controller.send(.main(.viewer(.leave)))
    controller.send(.main(.select(.mac("Studio.local"))))
    controller.send(.main(.open(id: "Studio.local")))
    #expect(controller.stage?.visit.shown != nil)
    #expect(isMacPage(controller.state.stage))
  }

  @Test("a Mac paired on the introduction's last page leaves that page there for the moment a quick connect takes")
  func pairsOnTheIntroduction() async throws {
    let (link, _, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: studio.key)
    defer { close() }
    choices.set(IntroductionProgress.mobile.last?.rawValue, forKey: "introduction")
    let identity = Identity.sample("iPhone")
    let (key, found) = (studio.key, FoundMac(name: "Studio", address: "Studio.local", online: nil))
    let controller = MobileController(
      device: .success(
        ThisDevice(identity: identity, store: PairedMacsStore(keeping: .unsaved(), seal: identity.seal))
      ),
      kind: .iPhone,
      search: MacSearch(nearby: Nearby { [found] }, tailnet: Tailnet(macs: { [] }), ask: { _, _, _ in .sharing(key) }),
      preferences: MobilePreferences(choices, kind: .iPhone),
      seams: .test(clock: ManualClock(), dial: { _, _, _, _, _ in link })
    )
    controller.enter(.active)
    controller.send(.main(.lookAgain))
    await untilObserved { !controller.search.directory.listed.isEmpty && !controller.search.isLooking }
    controller.send(.main(.open(id: "Studio.local")))
    #expect(controller.stage?.visit.shown != nil)
    #expect(controller.stage?.visit.shown?.page == nil)
  }

  @Test(
    "a Mac opened to control is only watched where the person went back, or chose its row, before its picture came"
  )
  func awayBeforeControl() async throws {
    let away: [(MobileEvent?, ViewerMode)] = [
      (nil, .controlling), (.goBack, .watching), (.main(.select(.mac("Studio.local"))), .watching),
    ]
    for (event, mode) in away {
      let (link, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: studio.key)
      defer { close() }
      let controller = try await window(over: link)
      controller.send(.openControlling("Studio.local"))
      if let event {
        controller.send(event)
      }
      try await host.showPicture()
      await untilObserved { controller.stage?.visit.shown?.onStage == true }
      #expect(controller.stage?.visit.shown?.chrome.chosen == mode)
    }
  }

  @Test("Watch beside Control opens the Mac to watch, though Start in Control is on")
  func watchesOnce() async throws {
    let (link, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: studio.key)
    defer { close() }
    let controller = try await window(over: link)
    controller.preferences.startsInControl = true
    controller.send(.openWatching("Studio.local"))
    try await host.showPicture()
    await untilObserved { controller.stage?.visit.shown?.onStage == true }
    #expect(controller.stage?.visit.shown?.chrome.chosen == .watching)
  }

  @Test("a Mac that didn't answer is tried again from its card as it was opened, whatever Start in Control says")
  func cardTriesAgainAsChosen() async throws {
    for mode in [ViewerMode.watching, .controlling] {
      let (link, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: studio.key)
      defer { close() }
      let answers = Mutex(false)
      let controller = try await window { _, _, _, _, _ throws(LinkError) in
        guard answers.withLock({ $0 }) else {
          throw .closed
        }
        return link
      }
      controller.preferences.startsInControl = mode == .watching
      controller.send(mode == .watching ? .openWatching("Studio.local") : .openControlling("Studio.local"))
      await untilObserved { controller.stage?.visit.shown?.unanswered == true }
      controller.send(.goBack)
      let card = try #require(controller.state.home.last)
      #expect(card.button == HomeWords.tryAgain)
      answers.withLock { $0 = true }
      controller.send(card.event)
      try await host.showPicture()
      await untilObserved { controller.stage?.visit.shown?.onStage == true }
      #expect(controller.stage?.visit.shown?.chrome.chosen == mode)
    }
  }

  @Test("the card's button opens its Mac as it says, also while that Mac is being opened the other way")
  func cardDoesAsItSays() async throws {
    for controls in [true, false] {
      let (link, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: studio.key)
      defer { close() }
      let controller = try await window(over: link)
      controller.preferences.startsInControl = controls
      controller.send(controls ? .openWatching("Studio.local") : .openControlling("Studio.local"))
      controller.send(.goBack)
      let card = try #require(controller.state.home.last)
      #expect(card.isOpening)
      #expect(card.button == (controls ? "Control" : "Watch"))
      controller.send(card.event)
      #expect(controller.state.front == .page)
      try await host.showPicture()
      await untilObserved { controller.stage?.visit.shown?.onStage == true }
      #expect(controller.stage?.visit.shown?.chrome.chosen == (controls ? .controlling : .watching))
    }
  }

  @Test("a picture left slides away as it was, over the home as it is now, until the page is out of sight")
  func leavesAsItWas() async throws {
    let (link, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: studio.key)
    defer { close() }
    let controller = try await window(over: link)
    controller.send(.main(.open(id: "Studio.local")))
    controller.send(.pageInSight(true))
    try await host.showPicture()
    await untilObserved { controller.state.isOnStage && controller.state.home.openNow != nil }
    controller.send(.main(.viewer(.leave)))
    // The system says so too as it takes the page away.
    controller.send(.goBack)
    #expect(controller.state.front == .list)
    #expect(controller.state.home.openNow == nil)
    #expect(controller.state.stage == .picture)
    #expect(controller.state.bar?.name == "Studio")
    #expect(controller.state.picture?.shape != nil)
    #expect(controller.stage?.pane.shape != nil)
    controller.send(.pageInSight(false))
    #expect(isMacPage(controller.state.stage))
    #expect(controller.state.bar == nil)
    #expect(controller.stage?.pane.shape == nil)
  }

  @Test("behind the list fewer pictures are asked for once the page slid away, and all of them as it is shown again")
  func behindTheList() async throws {
    let (link, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: studio.key)
    defer { close() }
    let controller = try await shown(over: link, from: host)
    controller.send(.goBack)
    controller.send(.pageInSight(false))
    #expect(try await cap(toldTo: host) == .fifteen)
    controller.send(.showVisit)
    #expect(try await cap(toldTo: host) == .sixty)
  }

  @Test("under Settings over all of the picture fewer are asked for, and all of them as it starts to go")
  func underSettings() async throws {
    let (link, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: studio.key)
    defer { close() }
    let controller = try await shown(over: link, from: host)
    controller.stage?.pane.stage.stands = { CGRect(x: 8, y: 118, width: 386, height: 241) }
    controller.send(.openSettings)
    controller.send(.sheetStands(CGRect(x: 0, y: 62, width: 402, height: 812)))
    #expect(try await cap(toldTo: host) == .fifteen)
    controller.send(.sheetStands(nil))
    #expect(try await cap(toldTo: host) == .sixty)
    #expect(controller.state.settings != nil)
  }

  @Test("with room for both the page stays in sight, so a visit left gives way at once")
  func besideTheListGivesWay() async throws {
    let (link, _, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: studio.key)
    defer { close() }
    let controller = try await window(over: link)
    controller.send(.oneColumn(false))
    controller.send(.pageInSight(true))
    controller.send(.main(.open(id: "Studio.local")))
    controller.send(.main(.viewer(.leave)))
    #expect(controller.state.front == .list)
    #expect(isMacPage(controller.state.stage))
  }

  @Test("going back from a pairing begun by a name typed withdraws it, as no row on the home would show it")
  func backWithdrawsTyped() async throws {
    let (link, _, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: .sample("Garage"))
    defer { close() }
    let controller = try await window(over: link)
    controller.send(.typed("garage.example.ts.net"))
    controller.send(.pairTyped)
    #expect(controller.state.bar?.name == "garage.example.ts.net")
    controller.send(.goBack)
    #expect(controller.stage?.visit.shown == nil)
    #expect(controller.state.front == .list)
  }

  @Test("a Mac forgotten on its page slides away as it was")
  func forgottenSlidesAway() async throws {
    let (link, _, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: studio.key)
    defer { close() }
    let controller = try await window(over: link)
    controller.send(.main(.select(.mac("Studio.local"))))
    controller.send(.pageInSight(true))
    let page = controller.state.stage
    controller.send(.settings(.forgetOpened(studio.choiceID)))
    await untilObserved { controller.state.home.empty != nil }
    #expect(controller.state.front == .list)
    #expect(controller.state.stage == page)
  }

  @Test("a picture gone back from takes input and is in front once the window has room for both, also narrowed again")
  func widerWindowShowsPicture() async throws {
    let (link, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: studio.key)
    defer { close() }
    let controller = try await window(over: link)
    controller.send(.main(.open(id: "Studio.local")))
    try await host.showPicture()
    await untilObserved { controller.state.isOnStage }
    controller.send(.goBack)
    #expect(isPictureCovered(controller))
    controller.send(.oneColumn(false))
    await untilObserved { !isPictureCovered(controller) }
    controller.send(.oneColumn(true))
    #expect(controller.state.front == .page)
  }

  @Test("a picture the list of Macs was brought over takes input as the window narrows to show it alone")
  func narrowerWindowShowsPicture() async throws {
    let (link, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: studio.key)
    defer { close() }
    let controller = try await window(over: link)
    controller.send(.oneColumn(false))
    controller.send(.main(.open(id: "Studio.local")))
    try await host.showPicture()
    await untilObserved { controller.state.isOnStage }
    controller.send(.columns(.both))
    #expect(isPictureCovered(controller))
    controller.send(.oneColumn(true))
    #expect(!isPictureCovered(controller))
  }

  // A window with Studio's picture on its page, in sight; nothing else reads what Studio is told.
  private func shown(over link: EchoLink.Link, from host: EchoLink.Link) async throws -> MobileController {
    let controller = try await window(over: link)
    controller.send(.main(.open(id: "Studio.local")))
    controller.send(.pageInSight(true))
    try await host.letInWithPicture()
    await untilObserved { controller.state.isOnStage }
    return controller
  }

  // The next cap the Mac is told.
  private func cap(toldTo host: EchoLink.Link) async throws -> FrameCap {
    while true {
      if case .frameCap(let cap) = try await host.control.receive() {
        return cap
      }
    }
  }

  private func isPictureCovered(_ controller: MobileController) -> Bool {
    controller.pictureCovered(in: controller.search.directory.listed)
  }
}
