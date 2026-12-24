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

  // A window over Studio, paired in `store` and listed by a look that ended, on a device with `camera`; every look runs
  // `looks`, and every dial finds `link`, or nobody.
  private func window(
    over link: EchoLink.Link? = nil,
    keeping store: PairedMacsStore? = nil,
    camera: ScanCamera = .none,
    looks: @escaping @Sendable () async -> Void = {}
  ) async throws -> MobileController {
    let identity = Identity.sample("iPad")
    let store = store ?? PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(studio)
    let controller = MobileController(
      device: .success(ThisDevice(identity: identity, store: store)),
      kind: .iPad,
      search: MacSearch(
        nearby: Nearby {
          await looks()
          return []
        },
        tailnet: Tailnet(macs: { [] }),
        ask: { _, _, _ in .noAnswer }
      ),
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
    await untilObserved { controller.state.home.everyMac.count == 1 && !controller.search.isLooking }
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

  @Test("while a page of the introduction shows ⌘N, ⌘O, ⌘R and ⌘K do nothing, and their items are greyed")
  func restUnderTheIntroduction() async throws {
    let controller = try await window()
    controller.send(.main(.select(.mac("Studio.local"))))
    let lit = controller.menu
    try #require(lit.addsMac && lit.open != nil && lit.looksAgain && lit.opensPalette)
    controller.preferences.introduction = IntroductionProgress(
      kept: IntroductionStep.find.rawValue,
      steps: IntroductionProgress.mobile,
      used: false
    )
    let resting = controller.menu
    #expect(!resting.addsMac && resting.open == nil && !resting.looksAgain && !resting.opensPalette)
    controller.send(.main(.select(.add)))
    controller.send(.openPalette)
    #expect(controller.state.scan == nil && controller.state.palette == nil)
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

  @Test("Open in File opens the Mac whose page shows, and is greyed with the list in front, a sheet up or one open")
  func opensThePage() async throws {
    let (link, _, close) = Link.memoryPair(viewer: .sample("iPad"), host: studio.key)
    defer { close() }
    let controller = try await window(over: link)
    controller.send(.main(.select(.mac("Studio.local"))))
    let open = try #require(controller.menu.open)
    controller.send(.openSettings)
    #expect(controller.menu.open == nil)
    controller.send(.closeSettings)
    controller.send(.goBack)
    #expect(controller.menu.open == nil)
    controller.send(.main(.select(.mac("Studio.local"))))
    controller.send(.main(open))
    #expect(controller.stage?.visit.shown?.address == "Studio.local")
    #expect(controller.menu.open == nil)
  }

  @Test(
    "Look Again in View looks once, and is greyed while a look runs or a picture is in front",
    .enabled(if: Frame.pictureDecodes)
  )
  func looksOnce() async throws {
    let (link, host, close) = Link.memoryPair(viewer: .sample("iPad"), host: studio.key)
    defer { close() }
    let looks = Recorder<Int>()
    let (hold, release) = AsyncStream<Void>.makeStream()
    let controller = try await window(over: link) {
      looks.record(1)
      if looks.all.count > 1 {
        for await _ in hold {}
      }
    }
    #expect(controller.menu.looksAgain)
    controller.send(.main(.lookAgain))
    await untilObserved { controller.search.isLooking }
    #expect(!controller.menu.looksAgain)
    release.finish()
    await untilObserved { !controller.search.isLooking }
    #expect(looks.all.count == 2)
    controller.send(.main(.open(id: "Studio.local")))
    try await host.showPicture()
    await untilObserved { controller.state.isOnStage }
    #expect(!controller.menu.looksAgain)
    controller.send(.goBack)
    #expect(controller.menu.looksAgain)
  }

  @Test("Look Again is greyed behind what hides the list of Macs, and not behind Actions or the sheet for adding one")
  func looksOnlyInSight() async throws {
    let over: [(String, MobileEvent)] = [
      ("Settings", .openSettings), ("Gestures", .showGestures),
      ("a name being changed", .main(.edit(.mac("Studio.local"), .onRow))),
    ]
    for (name, event) in over {
      let controller = try await window()
      controller.send(event)
      #expect(!controller.menu.looksAgain, "a look would run behind \(name)")
    }
    for event: MobileEvent in [.openPalette, .main(.select(.add))] {
      let controller = try await window()
      controller.send(event)
      await untilObserved { controller.menu.looksAgain }
    }
  }

  @Test("a name being changed goes with a Mac that pairing again replaced, and greys nothing after it")
  func replacedMacsNameGreysNothing() async throws {
    let store = PairedMacsStore(keeping: .unsaved(), seal: Identity.sample("iPad").seal)
    let controller = try await window(keeping: store)
    controller.send(.main(.edit(.mac("Studio.local"), .onRow)))
    #expect(!controller.menu.looksAgain)
    let again = PairedMac(name: "Studio", address: "Studio.local", key: .sample("Studio again"), mayConnectHere: false)
    try await store.remember(again)
    controller.send(.main(.lookAgain))
    await untilObserved { controller.search.directory.paired == [again] && !controller.search.isLooking }
    #expect(controller.menu.looksAgain)
  }

  @Test("Actions is greyed behind a sheet, where it would open unseen, and nothing opens it there")
  func actionsRestBehindSheets() async throws {
    let controller = try await window()
    let sheets: [(up: MobileEvent, down: MobileEvent)] = [
      (.openSettings, .closeSettings), (.showGestures, .closeGestures), (.main(.select(.add)), .scan(.cancel)),
      (.main(.edit(.mac("Studio.local"), .onRow)), .main(.editor(.cancel))),
    ]
    for sheet in sheets {
      controller.send(sheet.up)
      #expect(!controller.menu.opensPalette, "\(sheet.up)")
      controller.send(.openPalette)
      #expect(controller.state.palette == nil, "\(sheet.up)")
      controller.send(sheet.down)
    }
    #expect(controller.menu.opensPalette)
    controller.send(.openPalette)
    #expect(controller.state.palette != nil)
  }

  @Test(
    "the row lit in Actions stays the one Return runs as the Mac opened lets this device in, and rows before it run",
    .enabled(if: Frame.pictureDecodes)
  )
  func litRowStays() async throws {
    let (link, host, close) = Link.memoryPair(viewer: .sample("iPad"), host: studio.key)
    defer { close() }
    let controller = try await window(over: link)
    controller.send(.main(.open(id: "Studio.local")))
    controller.send(.openPalette)
    let lit = try #require(controller.state.palette?.chosen)
    try await host.showPicture()
    await untilObserved { controller.state.palette?.rows.first { $0.runs }?.action != lit }
    #expect(controller.state.palette?.chosen == lit)
  }

  @Test("the press of ⌘K that opened Actions, coming again as its field takes the keys, leaves it open")
  func actionsStayOpen() async throws {
    let controller = try await window()
    controller.send(.openPalette)
    controller.send(.palette(.appeared))
    #expect(!controller.menu.opensPalette)
    controller.send(.openPalette)
    #expect(controller.state.palette != nil)
  }

  @Test(
    "Look Again stays greyed over a Mac whose picture stopped, as when it locks, until the list of Macs is in front",
    .enabled(if: Frame.pictureDecodes)
  )
  func looksNotOverStopped() async throws {
    let (link, host, close) = Link.memoryPair(viewer: .sample("iPad"), host: studio.key)
    defer { close() }
    let controller = try await window(over: link)
    controller.send(.main(.open(id: "Studio.local")))
    try await host.showPicture()
    await untilObserved { controller.state.isOnStage }
    try await host.control.send(.notice(.locked))
    await untilObserved { controller.stage?.visit.shown?.chrome.hasPicture == false }
    #expect(!controller.menu.looksAgain)
    controller.send(.goBack)
    #expect(controller.menu.looksAgain)
  }

  @Test(
    "Look Again applies over a picture once the list of Macs, or the sheet for adding one, is over it",
    .enabled(if: Frame.pictureDecodes)
  )
  func looksOverPicture() async throws {
    let (link, host, close) = Link.memoryPair(viewer: .sample("iPad"), host: studio.key)
    defer { close() }
    let controller = try await window(over: link)
    controller.send(.oneColumn(false))
    controller.send(.main(.open(id: "Studio.local")))
    try await host.showPicture()
    await untilObserved { controller.state.isOnStage }
    #expect(!controller.menu.looksAgain)
    controller.send(.columns(.both))
    #expect(controller.menu.looksAgain)
    controller.send(.columns(.page))
    #expect(!controller.menu.looksAgain)
    controller.send(.main(.select(.add)))
    await untilObserved { controller.menu.looksAgain }
  }

  @Test(
    "the picture's size rests behind a sheet, where ⌘= can't answer, and not behind the list of Macs",
    .enabled(if: Frame.pictureDecodes)
  )
  func sizeRestsBehindSheets() async throws {
    let (link, host, close) = Link.memoryPair(viewer: .sample("iPad"), host: studio.key)
    defer { close() }
    let controller = try await window(over: link)
    controller.send(.oneColumn(false))
    controller.send(.main(.open(id: "Studio.local")))
    try await host.showPicture()
    await untilObserved { controller.menu.scaleOn }
    let sheets: [(up: MobileEvent, down: MobileEvent)] = [
      (.openSettings, .closeSettings), (.showGestures, .closeGestures), (.main(.select(.add)), .scan(.cancel)),
    ]
    for sheet in sheets {
      controller.send(sheet.up)
      #expect(!controller.menu.scaleOn, "\(sheet.up)")
      controller.send(sheet.down)
      #expect(controller.menu.scaleOn, "\(sheet.down)")
    }
    controller.send(.columns(.both))
    #expect(controller.menu.scaleOn)
  }
}
