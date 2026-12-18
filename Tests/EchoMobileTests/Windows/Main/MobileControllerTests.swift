import CoreGraphics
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

@testable import EchoFront
@testable import EchoLink
@testable import EchoMobile

// A wait for what never comes is cancelled at the time limit, which fails the test that waited.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct MobileControllerTests {
  private let choices = PreferenceStore.inMemory()

  // HID usages and `UIKeyModifierFlags`' bits, as UIKit gives them.
  private static let aUsage = 0x04
  private static let kUsage = 0x0E
  private static let controlFlag = 1 << 18
  private static let commandFlag = 1 << 20

  private func controller(
    paired: [PairedMac] = [],
    choice: MobileChoice? = nil,
    defaults: PreferenceStore? = nil,
    keeping: ListKeeping = .unsaved(),
    nearby: @escaping @Sendable () async -> [FoundMac],
    browse: NearbyLook.Browse = .underWay(after: .zero),
    ask: @escaping MacSearch.Ask = { _, _, _ in .noAnswer },
    dial: @escaping ViewerSession.Dial = { _, _, _, _, _ in throw .closed },
    signals: DeviceSignals = .cool,
    clock: any Clock<Duration> = ManualClock(),
    kind: DeviceKind = .iPad,
    openSettings: @escaping @MainActor @Sendable () -> Void = {}
  ) async throws -> MobileController {
    let identity = Identity.sample("iPad")
    let store = PairedMacsStore(keeping: keeping, seal: identity.seal)
    for mac in paired {
      try await store.remember(mac)
    }
    let preferences = MobilePreferences(defaults ?? choices, kind: kind)
    if let choice {
      preferences.choice = choice
    }
    return MobileController(
      device: .success(ThisDevice(identity: identity, store: store)),
      kind: kind,
      search: MacSearch(
        nearby: Nearby { NearbyLook(macs: await nearby(), browse: browse) },
        tailnet: Tailnet(macs: { [] }),
        ask: ask
      ),
      preferences: preferences,
      seams: .test(clock: clock, dial: dial, signals: signals, openSettings: openSettings)
    )
  }

  @Test("an empty look on a network with no Mac sends nobody to Settings; one Local Network refused does")
  func localNetworkOnlyWhenRefused() async throws {
    let looks = Recorder<Int>()
    let other = PreferenceStore.inMemory()
    let empty = try await controller {
      looks.record(1)
      return []
    }
    let refused = try await controller(defaults: other, nearby: { [] }, browse: .refused)
    empty.enter(.active)
    refused.enter(.active)
    await eventually { looks.all.count == 1 && empty.state.home.looking == nil }
    empty.send(.scan(.open))
    refused.send(.scan(.open))
    await eventually { refused.state.scan?.page.localNetwork != nil }
    guard let emptyPage = empty.state.scan?.page, let refusedPage = refused.state.scan?.page else {
      Issue.record("the sheet for adding a Mac didn't show")
      return
    }
    #expect(emptyPage.localNetwork == nil)
    #expect(emptyPage.groups.isEmpty)
    #expect(refusedPage.localNetwork == MobileWords.localNetworkOff)
  }

  @Test("the paste tip's button opens Echo's page in the system's Settings")
  func tipOpensSettings() async throws {
    let opened = Recorder<Int>()
    let controller = try await controller(nearby: { [] }, openSettings: { opened.record(1) })
    controller.send(.keys(.openSystemSettings))
    #expect(opened.all.count == 1)
  }

  @Test("a key held in the list of every key is added to the favorites, or taken off them, and kept")
  func favoriteKept() async throws {
    let controller = try await controller(nearby: { [] })
    controller.send(.keys(.favorite(.macCommand(.redo), true)))
    let added = MobilePreferences(choices, kind: .iPad)
      .keyRow
    #expect(added.row.more.last == .macCommand(.redo))
    controller.send(.keys(.favorite(.macCommand(.undo), false)))
    let removed = MobilePreferences(choices, kind: .iPad)
      .keyRow
    #expect(!removed.row.more.contains(.macCommand(.undo)))
    #expect(removed.row.middle == KeyRowCatalog.standard.middle)
  }

  @Test("Customize in the list of every key and in the menus opens Settings at Customize Keys")
  func customizeOpens() async throws {
    let controller = try await controller(nearby: { [] })
    controller.send(.keys(.activate(.customize)))
    #expect(controller.state.settings?.path == MobileSettingsSession.customizeKeys)
    controller.send(.closeSettings)
    controller.send(.customizeKeys)
    #expect(controller.state.settings?.path == MobileSettingsSession.customizeKeys)
  }

  @Test("a change in Customize Keys is kept, and a shortcut made there stands at the middle's end")
  func customizeKeeps() async throws {
    let controller = try await controller(nearby: { [] })
    controller.send(.customizeKeys)
    controller.send(.keyEditor(.remove(.tab)))
    let removed = MobilePreferences(choices, kind: .iPad)
      .keyRow
    #expect(!removed.row.placed.contains(.tab))
    controller.send(.keyEditor(.newShortcut))
    controller.send(.shortcutEditor(.modifier(3, true)))
    controller.send(.shortcutEditor(.key(1)))
    controller.send(.shortcutEditor(.save))
    let kept = MobilePreferences(choices, kind: .iPad).keyRow
    #expect(kept.shortcuts.count == 1)
    #expect(kept.row.middle.last == kept.shortcuts.first.map { KeyRowKey.shortcut($0.id) })
    #expect(controller.state.settings?.path == MobileSettingsSession.customizeKeys)
  }

  @Test("a keyboard plugged in counts as typing on it, so the keys row gives way at once")
  func keyboardPluggedIn() async throws {
    let controller = try await controller(nearby: { [] })
    let input = try #require(controller.stage?.pane.input)
    controller.keyboard(attached: false)
    #expect(input.lastInput == nil)
    controller.keyboard(attached: true)
    #expect(input.lastInput == .keyOrClick)
  }

  @Test("told a keyboard is attached while one already was, the stage keeps what the person last used")
  func keyboardAttachedAgain() async throws {
    let controller = try await controller(nearby: { [] })
    let input = try #require(controller.stage?.pane.input)
    controller.keyboard(attached: true)
    #expect(input.lastInput == nil)
  }

  @Test("Help › Gestures opens from the menu bar over the window, and closes with Done")
  func gestures() async throws {
    let controller = try await controller(nearby: { [] })
    #expect(controller.state.gestures == nil)
    controller.send(.showGestures)
    #expect(controller.state.gestures == GestureListPresenter.state(KeyboardChoice()))
    controller.send(.closeGestures)
    #expect(controller.state.gestures == nil)
  }

  @Test("Show Me Again closes Help › Gestures and Settings and puts the trackpad's lesson back, to play once more")
  func showLessonAgain() async throws {
    let preferences = MobilePreferences(choices, kind: .iPad)
    preferences.trackpadLessonDone = true
    let controller = try await controller(nearby: { [] })
    controller.send(.showGestures)
    controller.send(.openSettings)
    controller.send(.showLesson)
    #expect(controller.state.gestures == nil)
    #expect(controller.state.settings == nil)
    #expect(!MobilePreferences(choices, kind: .iPad).trackpadLessonDone)
  }

  @Test("Show Me Again partway through the trackpad's lesson starts it over at its first step")
  func showLessonStartsOver() async throws {
    let clock = ManualClock()
    let controller = try await controller(nearby: { [] }, clock: clock)
    let input = try #require(controller.stage?.pane.input)
    let picture = CGSize(width: 1000, height: 500)
    let slide = CGPoint(x: TrackpadLesson.moveTravel, y: 0)
    input.begin(VisitInput(clipboard: .empty, send: { _ in }))
    input.show(.controlling)
    input.cover(false)
    input.touchMode = .trackpad
    input.startLesson()
    clock.advance(by: TrackpadLesson.seen)
    input.pointerMoved(
      FingerMove(travel: slide, speed: 50, time: .zero, display: picture, room: picture.width),
      in: picture
    )
    #expect(input.lesson?.step == .click)
    controller.send(.showLesson)
    #expect(input.lesson?.step == .move)
  }

  @Test("a look runs when the scene becomes active and never while one is under way")
  func looksWhenActive() async throws {
    let (browse, ends) = AsyncStream<Void>.makeStream()
    let looks = Recorder<Int>()
    let controller = try await controller {
      looks.record(1)
      for await _ in browse {}
      return []
    }
    controller.enter(.active)
    await eventually { looks.all.count == 1 }
    controller.enter(.inactive)
    controller.enter(.active)
    controller.send(.main(.lookAgain))
    await settle()
    #expect(looks.all.count == 1)
    ends.finish()
    await eventually { controller.state.home.looking == nil }
    controller.enter(.active)
    await eventually { looks.all.count == 2 }
  }

  @Test("adding a Mac looks again, so a Mac that just turned sharing on is listed in its sheet")
  func addLooksAgain() async throws {
    let looks = Recorder<Int>()
    let controller = try await controller(
      nearby: {
        looks.record(1)
        return looks.all.count > 1 ? [FoundMac(name: "studio", address: "Studio.local", online: true)] : []
      },
      ask: { address, _, _ in address == "Studio.local" ? .sharing(KeyHash.sample("Studio")) : .noAnswer }
    )
    controller.enter(.active)
    await eventually { looks.all.count == 1 && controller.state.home.looking == nil }
    #expect(addPageMacs(controller).isEmpty)
    controller.send(.main(.select(.add)))
    await eventually { addPageMacs(controller) == ["Studio.local"] }
  }

  @Test("every way into adding a Mac opens its sheet over the window and looks exactly once")
  func everyWayIntoAdd() async throws {
    let ways: [(String, (MobileController) -> Void)] = [
      ("Add a Mac", { $0.send(.main(.select(.add))) }),
      ("Settings", { $0.send(.addMac) }),
      ("an outside request", { $0.take(.add, counting: FirstPicture()) }),
    ]
    for (way, add) in ways {
      let looks = Recorder<Int>()
      let controller = try await controller(
        nearby: {
          looks.record(1)
          return [FoundMac(name: "studio", address: "Studio.local", online: true)]
        },
        ask: { _, _, _ in .sharing(KeyHash.sample("Studio")) }
      )
      controller.enter(.active)
      await eventually { controller.state.home.everyMac.count == 1 && controller.state.home.looking == nil }
      controller.send(.main(.open(id: "Studio.local")))
      await eventually { controller.stage?.visit.shown?.ended == true }
      let before = looks.all.count
      add(controller)
      await eventually { looks.all.count > before && controller.state.home.looking == nil }
      await settle()
      #expect(looks.all.count == before + 1, "\(way) looked \(looks.all.count - before) times")
      #expect(controller.state.scan != nil, "\(way) didn't open the sheet for adding a Mac")
      #expect(controller.state.settings == nil)
    }
  }

  @Test("adding a Mac during a look looks once more after it, so a Mac shared meanwhile shows in its sheet")
  func addAfterLookUnderWay() async throws {
    let looks = Recorder<Int>()
    let (hold, release) = AsyncStream<Void>.makeStream()
    let controller = try await controller(
      nearby: {
        looks.record(1)
        guard looks.all.count > 1 else {
          for await _ in hold {}
          return []
        }
        return [FoundMac(name: "studio", address: "Studio.local", online: true)]
      },
      ask: { address, _, _ in address == "Studio.local" ? .sharing(KeyHash.sample("Studio")) : .noAnswer }
    )
    controller.enter(.active)
    await eventually { looks.all.count == 1 }
    controller.send(.main(.select(.add)))
    await settle()
    release.finish()
    await eventually { addPageMacs(controller) == ["Studio.local"] }
  }

  @Test("no look starts for the page for adding a Mac once the scene went to the background before the list was read")
  func noAddLookInBackground() async throws {
    let looks = Recorder<Int>()
    let controller = try await controller {
      looks.record(1)
      return []
    }
    controller.enter(.active)
    await eventually { looks.all.count == 1 && controller.state.home.looking == nil }
    controller.send(.main(.select(.add)))
    controller.enter(.background)
    await settle()
    #expect(looks.all.count == 1)
  }

  // The Macs the page for adding a Mac lists to pair with, by id; none while another page shows.
  private func addPageMacs(_ controller: MobileController) -> [String] {
    let groups = controller.state.scan?.page.groups ?? []
    return groups.flatMap(\.macs)
      .map(\.id)
  }

  @Test("no look runs in the background")
  func noLookInBackground() async throws {
    let looks = Recorder<Int>()
    let controller = try await controller {
      looks.record(1)
      return []
    }
    controller.enter(.background)
    controller.enter(.inactive)
    await settle()
    #expect(looks.all.isEmpty)
  }

  @Test("no look runs as the scene becomes active while a visit is under way")
  func noLookDuringVisit() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: KeyHash.sample("Studio"))
    defer { close() }
    let looks = Recorder<Int>()
    let controller = try await controller(
      nearby: {
        looks.record(1)
        return []
      },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.stage?.visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    try #require(await host.saysHello())
    controller.enter(.inactive)
    controller.enter(.active)
    await settle()
    #expect(looks.all.isEmpty)
  }

  @Test("a look runs as the person leaves a visit")
  func looksAsVisitLeaves() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: KeyHash.sample("Studio"))
    defer { close() }
    let looks = Recorder<Int>()
    let controller = try await controller(
      nearby: {
        looks.record(1)
        return []
      },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.stage?.visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    try #require(await host.saysHello())
    controller.enter(.active)
    controller.send(.main(.viewer(.toggleStats)))
    await settle()
    #expect(looks.all.isEmpty)
    controller.send(.main(.viewer(.leave)))
    #expect(controller.stage?.visit.shown == nil)
    await eventually { looks.all.count == 1 }
  }

  @Test("no look starts by itself once the scene is no longer active")
  func noLookOnceSceneLeft() async throws {
    let looks = Recorder<Int>()
    let controller = try await controller {
      looks.record(1)
      return []
    }
    controller.enter(.active)
    controller.enter(.background)
    await settle()
    controller.stage?.visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    controller.enter(.active)
    controller.send(.main(.viewer(.leave)))
    controller.enter(.background)
    await settle()
    #expect(looks.all.isEmpty)
  }

  @Test("no look starts by itself once a visit is open")
  func noLookOnceVisitOpen() async throws {
    let looks = Recorder<Int>()
    let controller = try await controller {
      looks.record(1)
      return []
    }
    controller.enter(.active)
    controller.stage?.visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    await settle()
    controller.send(.main(.viewer(.leave)))
    controller.stage?.visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    await settle()
    #expect(looks.all.isEmpty)
  }

  @Test("a visit closes its link as the scene goes to the background, and carries on as it comes back soon")
  func backgroundPausesVisit() async throws {
    let viewerKey = KeyHash.sample("iPad")
    let hostKey = KeyHash.sample("Studio")
    let (first, host, closeFirst) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let (second, hostAgain, closeSecond) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer {
      closeFirst()
      closeSecond()
    }
    let dials = Recorder<Int>()
    let controller = try await controller(
      nearby: { [] },
      dial: { _, _, _, _, _ in
        dials.record(1)
        return dials.all.count == 1 ? first : second
      }
    )
    controller.stage?.visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    try #require(await host.saysHello())
    controller.enter(.background)
    await #expect(throws: LinkError.self) {
      try await host.control.receive()
    }
    #expect(controller.stage?.visit.shown?.ended == false)
    controller.enter(.active)
    try #require(await hostAgain.saysHello())
    #expect(dials.all.count == 2)
  }

  @Test("a Mac typed by an address no look saw it at has its row chosen once it lets this iPad in")
  func typedAddressChoosesItsMac() async throws {
    let studioKey = KeyHash.sample("Studio")
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    defer { close() }
    var studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    studio.routes = [try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 7]))]
    let controller = try await controller(
      paired: [studio],
      nearby: { [] },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 1 && controller.state.home.looking == nil }
    controller.send(.main(.select(.add)))
    controller.send(.typed("100.64.0.7"))
    controller.send(.pairTyped)
    try await host.welcome()
    await eventually { controller.state.selected == .mac("Studio.local") }
  }

  @Test("a found Mac paired from its row stays chosen as it lets this iPad in")
  func pairedFromRowStaysChosen() async throws {
    let (controller, _, close) = try await pairFound()
    defer { close() }
    #expect(controller.state.selected == .mac("Studio.local"))
  }

  @Test("a found Mac paired from its row shows why its picture can't come")
  func pairedFromRowShowsItsMessage() async throws {
    let (controller, host, close) = try await pairFound()
    defer { close() }
    try await host.control.send(.notice(.screenRecordingOff))
    await eventually { controller.stage?.visit.shown?.chrome.message?.isBusy == false }
    let message = try #require(controller.stage?.visit.shown?.chrome.message)
    #expect(controller.state.stage == .message(message))
    #expect(controller.state.bar != nil)
  }

  @Test("a found Mac paired from its row stays chosen after the person leaves it")
  func pairedFromRowStaysChosenAfterLeave() async throws {
    let (controller, _, close) = try await pairFound()
    defer { close() }
    controller.send(.main(.viewer(.leave)))
    #expect(controller.state.selected == .mac("Studio.local"))
  }

  @Test("a Mac paired again from its row stays chosen and shows the code to compare")
  func pairedAgainShowsItsCode() async throws {
    let (controller, _, close) = try await pairAgain()
    defer { close() }
    let message = try #require(controller.stage?.visit.shown?.chrome.message)
    #expect(controller.state.selected == .mac("Studio.local"))
    #expect(controller.state.stage == .message(message))
    #expect(controller.state.bar != nil)
  }

  @Test("a Mac paired again that no look lists shows the code to compare on the page for adding a Mac")
  func pairedAgainUnlistedShowsItsCode() async throws {
    let (controller, _, close) = try await pairAgain(found: [])
    defer { close() }
    let message = try #require(controller.stage?.visit.shown?.chrome.message)
    #expect(controller.state.selected == .add)
    #expect(controller.state.stage == .message(message))
  }

  @Test("a Mac paired again from its row stays chosen as it lets this iPad in")
  func pairedAgainStaysChosen() async throws {
    let (controller, host, close) = try await pairAgain()
    defer { close() }
    await controller.matchCodes()
    try await host.control.send(.pairResult(PairResult(allowed: true)))
    let clock = try #require(controller.clock as? ManualClock)
    // The pairing's own waits pass on the test's clock.
    await eventually {
      clock.advance(by: .milliseconds(100))
      return controller.state.home.everyMac.map(\.summary.name) == ["Work", "Studio"]
    }
    #expect(controller.state.selected == .mac("Studio.local"))
  }

  @Test("a Mac paired again from its row stays chosen after the person cancels")
  func pairedAgainStaysChosenAfterCancel() async throws {
    let (controller, _, close) = try await pairAgain()
    defer { close() }
    controller.send(.main(.viewer(.leave)))
    #expect(controller.state.selected == .mac("Studio.local"))
  }

  @Test(
    "a draw lists the Macs once, with a visit under way and the keys row up",
    .enabled(if: Frame.pictureDecodes)
  )
  func oneListingPerDraw() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    #expect(controller.state.keys != nil)
    let listings = MacListings()
    let state = MacListings.$counting.withValue(listings) {
      controller.state
    }
    #expect(listings.listed == 1)
    #expect(state.windowItems != nil)
  }

  @Test("at launch the list is in front")
  func listInFrontAtLaunch() async throws {
    let controller = try await twoPaired()
    #expect(controller.state.front == .list)
  }

  @Test("choosing a Mac puts its page in front")
  func choosingMacShowsItsPage() async throws {
    let controller = try await twoPaired()
    controller.send(.main(.select(.mac("Studio.local"))))
    #expect(controller.state.front == .page)
    #expect(controller.state.selected == .mac("Studio.local"))
  }

  @Test("until the paired Macs are read, nothing is chosen and no page shows")
  func nothingBeforeMacsRead() async throws {
    let controller = try await controller(
      paired: [PairedMac(name: "Work", address: "Work.local", key: KeyHash.sample("Work"), mayConnectHere: false)],
      nearby: { [] }
    )
    #expect(controller.state.selected == nil)
    #expect(controller.state.stage == .ground)
    controller.enter(.active)
    await eventually { controller.state.selected == .mac("Work.local") }
  }

  @Test("a kept choice comes back, with its page in front, once its Mac is listed")
  func keptChoiceComesBack() async throws {
    let studio = Chosen.mac(choiceID: ListedMac.choiceID(key: KeyHash.sample("Studio")))
    let controller = try await twoPaired(choice: MobileChoice(chosen: studio, front: .page))
    #expect(controller.state.selected == .mac("Studio.local"))
    #expect(controller.state.front == .page)
  }

  @Test("a kept choice of a Mac no longer listed falls to the first Mac")
  func keptChoiceGoneFallsToFirst() async throws {
    let gone = Chosen.mac(choiceID: ListedMac.choiceID(key: KeyHash.sample("Gone")))
    let controller = try await twoPaired(choice: MobileChoice(chosen: gone, front: .page))
    #expect(controller.state.selected == .mac("Work.local"))
  }

  @Test("a kept choice of a Mac that isn't paired is let go for the first Mac, which stays chosen once a look lists it")
  func keptUnpairedLetGo() async throws {
    let controller = try await controller(
      paired: [PairedMac(name: "Work", address: "Work.local", key: KeyHash.sample("Work"), mayConnectHere: false)],
      choice: MobileChoice(chosen: .mac(choiceID: "Den.local"), front: .page),
      nearby: { [FoundMac(name: "den", address: "Den.local", online: true)] },
      ask: { [denKey = KeyHash.sample("Den")] address, _, _ in address == "Den.local" ? .sharing(denKey) : .noAnswer }
    )
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 2 && controller.state.home.looking == nil }
    #expect(controller.state.selected == .mac("Work.local"))
  }

  @Test("the page for adding a Mac, kept, comes back as that page")
  func keptAddComesBack() async throws {
    let controller = try await twoPaired(choice: MobileChoice(chosen: .add, front: .page))
    #expect(controller.state.selected == .add)
    guard case .add = controller.state.stage else {
      Issue.record("the page for adding a Mac didn't show")
      return
    }
  }

  @Test("the row chosen and the column in front are where a controller made again over the same preferences opens")
  func choiceOutlivesController() async throws {
    let defaults = choices
    let first = try await twoPaired(defaults: defaults)
    first.send(.main(.select(.mac("Studio.local"))))
    let next = try await twoPaired(defaults: defaults)
    #expect(next.state.selected == .mac("Studio.local"))
    #expect(next.state.front == .page)
  }

  @Test("the choice kept follows the row chosen and the column in front")
  func choiceToKeepFollows() async throws {
    let defaults = choices
    let controller = try await twoPaired(defaults: defaults)
    controller.send(.main(.select(.mac("Studio.local"))))
    let studio = Chosen.mac(choiceID: ListedMac.choiceID(key: KeyHash.sample("Studio")))
    #expect(MobilePreferences(defaults, kind: .iPad).choice == MobileChoice(chosen: studio, front: .page))
    controller.send(.goBack)
    #expect(MobilePreferences(defaults, kind: .iPad).choice == MobileChoice(chosen: studio, front: .list))
  }

  @Test("choosing Add a Mac opens its sheet, and what is chosen and in front stays")
  func choosingAddOpensItsSheet() async throws {
    let controller = try await twoPaired()
    let (front, selected) = (controller.state.front, controller.state.selected)
    controller.send(.main(.select(.add)))
    #expect(controller.state.scan?.title == "Add a Mac")
    #expect(controller.state.front == front)
    #expect(controller.state.selected == selected)
  }

  @Test("pairing with a Mac by the name typed puts its page in front")
  func pairingTypedShowsItsPage() async throws {
    let controller = try await controller(nearby: { [] })
    controller.send(.typed("100.64.0.7"))
    controller.send(.pairTyped)
    #expect(controller.state.front == .page)
  }

  @Test("going back puts the list in front and keeps the choice")
  func goingBackKeepsChoice() async throws {
    let controller = try await twoPaired()
    controller.send(.main(.select(.mac("Studio.local"))))
    controller.send(.goBack)
    #expect(controller.state.front == .list)
    #expect(controller.state.selected == .mac("Studio.local"))
  }

  @Test("the list of Macs stays as the system's sidebar button left it")
  func sidebarButtonIsKept() async throws {
    let controller = try await twoPaired()
    #expect(controller.state.columns == .both)
    controller.send(.columns(.page))
    #expect(controller.state.columns == .page)
    controller.send(.columns(.both))
    #expect(controller.state.columns == .both)
  }

  @Test("a visit goes on while the list is in front")
  func visitGoesOnBehindList() async throws {
    let studioKey = KeyHash.sample("Studio")
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    defer { close() }
    let controller = try await controller(
      paired: [PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)],
      nearby: { [] },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 1 }
    controller.send(.main(.open(id: "Studio.local")))
    try #require(await host.saysHello())
    #expect(controller.state.front == .page)
    controller.send(.goBack)
    try await host.control.send(.welcome(Welcome(name: "Studio", paired: true)))
    try await host.control.send(.notice(.screenRecordingOff))
    await eventually { controller.stage?.visit.shown?.chrome.message?.isBusy == false }
    #expect(controller.state.front == .list)
    controller.send(.main(.select(.mac("Studio.local"))))
    #expect(controller.state.front == .page)
    #expect(controller.state.bar != nil)
  }

  @Test(
    "one column wide, nothing goes to the Mac while the home is in front of its visit, and Show gives it back",
    .enabled(if: Frame.pictureDecodes)
  )
  func homeInFrontCoversPicture() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let input = try #require(controller.stage?.pane.input)
    #expect(!input.covered)
    controller.send(.goBack)
    await eventually { input.covered }
    #expect(controller.state.keys == nil)
    controller.send(.showVisit)
    await eventually { !input.covered }
  }

  @Test(
    "the palette covers a controlled Mac's picture, so nothing typed in it goes there, and once gone gives it back",
    .enabled(if: Frame.pictureDecodes)
  )
  func paletteCoversPicture() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let input = try #require(controller.stage?.pane.input)
    controller.send(.openPalette)
    controller.send(.palette(.appeared))
    #expect(controller.state.palette?.typing == true)
    #expect(input.covered)
    #expect(!input.controlling)
    #expect(!input.takesKeys)
    controller.send(.palette(.query("send")))
    #expect(controller.state.palette?.query == "send")
    controller.send(.palette(.escape))
    controller.send(.palette(.escape))
    #expect(controller.state.palette == nil)
    await settle()
    #expect(!input.controlling)
    controller.send(.palette(.dismissed))
    #expect(input.controlling)
  }

  @Test(
    "the palette closed before it ever came on screen gives the picture back at once, and opens again",
    .enabled(if: Frame.pictureDecodes)
  )
  func paletteClosedUnshown() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let input = try #require(controller.stage?.pane.input)
    controller.send(.openPalette)
    controller.send(.openPalette)
    #expect(input.controlling)
    controller.send(.openPalette)
    #expect(controller.state.palette != nil)
  }

  @Test(
    "⌃⌘K holds the picture's input in the same turn, so a key typed right after it never reaches the Mac",
    .enabled(if: Frame.pictureDecodes)
  )
  func paletteHoldsInputAtOnce() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let input = try #require(controller.stage?.pane.input)
    #expect(!input.began(.test(Self.kUsage, Self.controlFlag | Self.commandFlag, "k")))
    #expect(controller.state.palette != nil)
    #expect(!input.controlling)
    #expect(!input.takesKeys)
    #expect(input.began(.test(Self.aUsage, 0, "a")))
    #expect(input.ended(.test(Self.aUsage, 0, "a")))
  }

  @Test(
    "an iPhone's Actions key, before the arrows, opens the palette, its field taking keys, holding input, not the row",
    .enabled(if: Frame.pictureDecodes)
  )
  func actionsKeyOpensPalette() async throws {
    let (controller, close) = try await controlling(kind: .iPhone)
    defer { close() }
    let input = try #require(controller.stage?.pane.input)
    let right = try #require(controller.state.keys?.right)
    let arrows = try #require(right.firstIndex(of: .arrows))
    #expect(arrows > right.startIndex)
    #expect(right[arrows - 1] == .palette)
    #expect(controller.state.keys?.cap(for: .palette)?.name == "Actions")
    controller.send(.keys(.press(.palette)))
    #expect(controller.state.palette == nil)
    #expect(input.controlling)
    controller.send(.keys(.lift(.palette)))
    #expect(controller.state.palette?.typing == true)
    #expect(!input.controlling)
    #expect(!input.takesKeys)
    #expect(controller.state.keys?.isEnabled == true)
    controller.send(.palette(.close))
    controller.send(.palette(.dismissed))
    #expect(input.controlling)
  }

  @Test("an iPad's keys row has no Actions key", .enabled(if: Frame.pictureDecodes))
  func noActionsKeyOnIPad() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    #expect(controller.state.keys?.right.contains(.palette) == false)
  }

  @Test(
    "Send Files… in the palette brings up the Files picker only once the palette has gone",
    .enabled(if: Frame.pictureDecodes)
  )
  func paletteRunsAfterLeaving() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    controller.send(.openPalette)
    controller.send(.palette(.appeared))
    controller.send(.palette(.run(.sendFiles)))
    #expect(controller.state.palette == nil)
    #expect(controller.picking == nil)
    controller.send(.palette(.dismissed))
    #expect(controller.picking == .files)
    controller.picked(nil)
    #expect(controller.picking == nil)
  }

  @Test(
    "an action run from the palette comes first under Recent the next time it opens, as the device keeps it",
    .enabled(if: Frame.pictureDecodes)
  )
  func paletteRemembersRun() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    controller.send(.openPalette)
    controller.send(.palette(.appeared))
    controller.send(.palette(.run(.toggleStats)))
    controller.send(.palette(.dismissed))
    controller.send(.openPalette)
    let recent = controller.state.palette?.sections.first
    #expect(recent?.title == PaletteWords.recent)
    #expect(recent?.rows.map(\.action) == [.toggleStats])
    #expect(MobilePreferences(choices, kind: .iPad).paletteRecents == [.toggleStats])
  }

  @Test(
    "the palette's hold passes to its picker, keeping keys and the Mac's menu off until it goes; files still drop",
    .enabled(if: Frame.pictureDecodes)
  )
  func pickerHoldsInput() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let input = try #require(controller.stage?.pane.input)
    let files = try #require(controller.stage?.visit.files)
    controller.send(.openPalette)
    controller.send(.palette(.appeared))
    controller.send(.palette(.run(.sendPhotos)))
    controller.send(.palette(.dismissed))
    #expect(controller.picking == .photos)
    #expect(!input.controlling)
    #expect(!input.takesKeys)
    #expect(controller.menu.mac?.items.sends == false)
    await settle()
    #expect(!input.controlling)
    #expect(files.drag(over: true))
    files.drag(over: false)
    controller.picked(nil)
    #expect(input.controlling)
    #expect(controller.menu.mac?.items.sends == true)
  }

  @Test(
    "Show Keyboard run from the palette on a phone brings the keyboard up over the picture once the palette is gone",
    .enabled(if: Frame.pictureDecodes)
  )
  func paletteShowsTheKeyboard() async throws {
    let (controller, close) = try await controlling(kind: .iPhone)
    defer { close() }
    let input = try #require(controller.stage?.pane.input)
    controller.keyboard(attached: false)
    controller.send(.toggleKeys)
    controller.send(.openPalette)
    controller.send(.palette(.appeared))
    #expect(controller.state.palette?.rows.contains { $0.action == .toggleKeyboard && $0.runs } == true)
    controller.send(.palette(.run(.toggleKeyboard)))
    controller.send(.palette(.dismissed))
    #expect(input.typing)
  }

  @Test(
    "Give Back Control run as the palette leaves doesn't take control again once control was given back meanwhile",
    .enabled(if: Frame.pictureDecodes)
  )
  func paletteToggleKeepsItsAim() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let input = try #require(controller.stage?.pane.input)
    controller.send(.openPalette)
    controller.send(.palette(.appeared))
    controller.send(.palette(.run(.toggleControl)))
    controller.send(.main(.viewer(.watch)))
    controller.send(.palette(.dismissed))
    await settle()
    #expect(!input.controlling)
    #expect(controller.stage?.visit.shown?.chrome.mode != .controlling)
  }

  @Test(
    "a row run as the palette leaves doesn't run once it is gone if it no longer can, as once the Mac locks",
    .enabled(if: Frame.pictureDecodes)
  )
  func paletteRowRevalidates() async throws {
    let (controller, mac, close) = try await watching()
    defer { close() }
    controller.send(.openPalette)
    controller.send(.palette(.appeared))
    controller.send(.palette(.run(.sendFiles)))
    try await mac.control.send(.notice(.locked))
    await untilObserved { controller.stage?.visit.paletteStanding == .locked }
    controller.send(.palette(.dismissed))
    #expect(controller.picking == nil)
  }

  @Test(
    "Send Files runs while watching, and files picked to be saved go to a Mac that keeps them, still watched",
    .enabled(if: Frame.pictureDecodes)
  )
  func pickedWhileWatchingSaved() async throws {
    let (controller, mac, close) = try await watching(keeps: true)
    defer { close() }
    var streams = mac.fileStreams()
      .makeAsyncIterator()
    try pickFiles(controller)
    controller.picked(.files([try Self.notes()]))
    let stream = try #require(await streams.next())
    guard case .offer(let offer) = try await stream.next() else {
      Issue.record("nothing was offered")
      return
    }
    #expect(offer.purpose == .kept)
    #expect(controller.stage?.visit.shown?.chrome.chosen == .watching)
    await stream.end()
  }

  @Test(
    "files picked while watching to be placed take control, say why, and are placed",
    .enabled(if: Frame.pictureDecodes)
  )
  func pickedWhileWatchingPlaced() async throws {
    let (controller, _, close) = try await watching(sent: .place)
    defer { close() }
    let asked = Told<Int>()
    try pickFiles(controller)
    #expect(controller.stage?.visit.shown?.chrome.chosen == .watching)
    controller.picked(
      .promised(name: "Notes.txt", count: 1) {
        asked.record(1)
        return nil
      }
    )
    await asked.until { !asked.all.isEmpty }
    #expect(controller.stage?.visit.shown?.chrome.chosen == .controlling)
    #expect(controller.stage?.visit.shown?.takenFor == .files)
  }

  @Test("a picker opened while watching and cancelled leaves the Mac watched", .enabled(if: Frame.pictureDecodes))
  func pickerCancelledWhileWatching() async throws {
    let (controller, _, close) = try await watching()
    defer { close() }
    try pickFiles(controller)
    controller.picked(nil)
    #expect(controller.picking == nil)
    #expect(controller.stage?.visit.shown?.chrome.chosen == .watching)
    #expect(controller.stage?.visit.shown?.takenFor == nil)
  }

  @Test(
    "files picked while watching a Mac that locked meanwhile take no control and go nowhere",
    .enabled(if: Frame.pictureDecodes)
  )
  func pickedWhileWatchingLocked() async throws {
    let (controller, mac, close) = try await watching(sent: .place)
    defer { close() }
    let asked = Recorder<Int>()
    try pickFiles(controller)
    try await mac.control.send(.notice(.locked))
    await untilObserved { controller.stage?.visit.paletteStanding == .locked }
    controller.picked(
      .promised(name: "Notes.txt", count: 1) {
        asked.record(1)
        return nil
      }
    )
    // Files that go are asked for from the app as they are taken, before it hands them over.
    #expect(controller.stage?.visit.files?.getting == nil)
    #expect(asked.all.isEmpty)
    #expect(controller.stage?.visit.shown?.chrome.mode == .watching)
    #expect(controller.stage?.visit.shown?.takenFor == nil)
  }

  @Test(
    "files to be placed, picked as the person controlled, go nowhere once they chose Watch, which stays",
    .enabled(if: Frame.pictureDecodes)
  )
  func pickedAfterChoosingWatch() async throws {
    let (controller, _, close) = try await watching(sent: .place)
    defer { close() }
    let asked = Recorder<Int>()
    controller.send(.main(.viewer(.control)))
    await untilObserved { controller.stage?.visit.shown?.chrome.mode == .controlling }
    try pickFiles(controller)
    controller.send(.main(.viewer(.watch)))
    controller.picked(
      .promised(name: "Notes.txt", count: 1) {
        asked.record(1)
        return nil
      }
    )
    // Files that go are asked for from the app as they are taken, before it hands them over.
    #expect(controller.stage?.visit.files?.getting == nil)
    #expect(asked.all.isEmpty)
    #expect(controller.stage?.visit.shown?.chrome.chosen == .watching)
    #expect(controller.stage?.visit.shown?.chrome.transfer != nil)
  }

  @Test(
    "files picked to be saved on a Mac that keeps none go nowhere and leave it watched",
    .enabled(if: Frame.pictureDecodes)
  )
  func savedNeverTakesControl() async throws {
    let (controller, _, close) = try await watching()
    defer { close() }
    try pickFiles(controller)
    controller.picked(.files([try Self.notes()]))
    #expect(controller.stage?.visit.sendRoute == .save)
    #expect(controller.stage?.visit.shown?.chrome.chosen == .watching)
    #expect(controller.stage?.visit.shown?.takenFor == nil)
  }

  @Test("a Show row shows the display it names, asked for by its id", .enabled(if: Frame.pictureDecodes))
  func showRowAsksByID() async throws {
    let (controller, close) = try await controllingTwoDisplays()
    defer { close() }
    controller.send(.openPalette)
    controller.send(.palette(.appeared))
    controller.send(.palette(.run(.showDisplay(2))))
    controller.send(.palette(.dismissed))
    await eventually { controller.stage?.visit.place?.display == 2 }
    #expect(controller.stage?.visit.place?.display == 2)
  }

  @Test(
    "files picked go nowhere once another display was chosen since the picker opened",
    .enabled(if: Frame.pictureDecodes)
  )
  func pickedAfterAnotherDisplay() async throws {
    let (controller, close) = try await controllingTwoDisplays()
    defer { close() }
    let asked = Recorder<Int>()
    controller.send(.openPalette)
    controller.send(.palette(.appeared))
    controller.send(.palette(.run(.sendFiles)))
    controller.send(.palette(.dismissed))
    controller.send(.main(.viewer(.showDisplay(2))))
    await eventually { controller.stage?.visit.place?.display == 2 }
    controller.picked(
      .promised(name: "Notes.txt", count: 1) {
        asked.record(1)
        return nil
      }
    )
    await settle()
    #expect(asked.all.isEmpty)
    #expect(controller.stage?.visit.shown?.chrome.transfer == nil)
  }

  @Test(
    "files picked go nowhere once control was given back and taken again since the picker opened, as the card says",
    .enabled(if: Frame.pictureDecodes)
  )
  func pickedAfterControlRetaken() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let asked = Recorder<Int>()
    controller.send(.openPalette)
    controller.send(.palette(.appeared))
    controller.send(.palette(.run(.sendFiles)))
    controller.send(.palette(.dismissed))
    controller.send(.main(.viewer(.watch)))
    controller.send(.main(.viewer(.control)))
    controller.picked(
      .promised(name: "Notes.txt", count: 1) {
        asked.record(1)
        return nil
      }
    )
    await settle()
    #expect(asked.all.isEmpty)
    #expect(controller.stage?.visit.shown?.chrome.transfer != nil)
  }

  @Test(
    "files picked and copied while control was given back and taken again never go, and their copies are removed",
    .enabled(if: Frame.pictureDecodes)
  )
  func pickedCopiesDroppedAfterControlRetaken() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let folder = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let file = folder.appending(path: "Notes.txt")
    try Data("notes".utf8)
      .write(to: file)
    controller.send(.openPalette)
    controller.send(.palette(.appeared))
    controller.send(.palette(.run(.sendFiles)))
    controller.send(.palette(.dismissed))
    controller.picked(
      .promised(name: "Notes.txt", count: 1) { @MainActor in
        controller.send(.main(.viewer(.watch)))
        controller.send(.main(.viewer(.control)))
        return HandedOver(files: [file], folder: folder, missed: 0)
      }
    )
    await eventually { !FileManager.default.fileExists(atPath: folder.path) }
    #expect(controller.stage?.visit.shown?.chrome.transfer == nil)
  }

  @Test(
    "a Files picker that failed says on the files card that the files couldn't be read, rather than nothing",
    .enabled(if: Frame.pictureDecodes)
  )
  func failedPickerShowsOnTheCard() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    controller.send(.openPalette)
    controller.send(.palette(.appeared))
    controller.send(.palette(.run(.sendFiles)))
    controller.send(.palette(.dismissed))
    controller.pickFailed()
    await eventually { controller.stage?.visit.shown?.chrome.transfer != nil }
    let card = controller.stage?.visit.shown?.chrome.transfer
    #expect(card?.line == "This iPad couldn't read the files you picked.")
    #expect(card?.mark == .problem)
  }

  @Test(
    "Send Files… chosen with the list of Macs in front of a controlled visit brings the visit back before its picker",
    .enabled(if: Frame.pictureDecodes)
  )
  func pickingFromTheList() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    controller.send(.goBack)
    controller.send(.openPalette)
    controller.send(.palette(.appeared))
    controller.send(.palette(.run(.sendFiles)))
    controller.send(.palette(.dismissed))
    #expect(controller.picking == .files)
    #expect(controller.state.front == .page)
  }

  @Test("a key from a keyboard GameController missed shows the palette's keyboard hints, as the stage knows it")
  func paletteHintsFollowAKeyTyped() async throws {
    let controller = try await controller(nearby: { [] })
    let input = try #require(controller.stage?.pane.input)
    controller.send(.toggleKeys)
    controller.keyboard(attached: false)
    controller.send(.openPalette)
    controller.send(.palette(.appeared))
    #expect(controller.state.palette?.hints.isEmpty == true)
    controller.send(.palette(.close))
    controller.send(.palette(.dismissed))
    _ = input.began(.test(Self.aUsage, 0, "a"))
    _ = input.ended(.test(Self.aUsage, 0, "a"))
    controller.send(.openPalette)
    #expect(controller.state.palette?.hints.isEmpty == false)
  }

  @Test(
    "with the list of Macs over a controlled visit the keys stay here, so ⌘K opens Actions",
    .enabled(if: Frame.pictureDecodes)
  )
  func coveredVisitLeavesTheKeysHere() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    #expect(!controller.menu.showsKeys)
    controller.send(.goBack)
    #expect(controller.menu.showsKeys)
    #expect(PaletteShortcut.chord(showsKeys: controller.menu.showsKeys) == PaletteShortcut.menu)
  }

  @Test("a palette opened by touch lights the first row that runs, as its field takes the keys, and Return runs it")
  func returnAfterTouchRunsChosen() async throws {
    let controller = try await controller(nearby: { [] })
    controller.send(.openPalette)
    controller.send(.palette(.appeared))
    let chosen = try #require(controller.state.palette?.chosen)
    #expect(chosen == .gestures)
    #expect(controller.state.palette?.lit == chosen)
    controller.send(.palette(.runChosen))
    #expect(controller.state.palette == nil)
    controller.send(.palette(.dismissed))
    #expect(controller.state.gestures != nil)
  }

  @Test(
    "Take Control with the list of Macs over the picture puts the list away, so input goes where the bar says",
    .enabled(if: Frame.pictureDecodes)
  )
  func takeControlUncovers() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let input = try #require(controller.stage?.pane.input)
    controller.send(.main(.viewer(.watch)))
    await eventually { !input.controlling }
    controller.send(.columns(.both))
    await eventually { input.covered }
    controller.send(.main(.viewer(.control)))
    await eventually { input.controlling }
    #expect(!input.covered)
    #expect(controller.state.columns == .page)
  }

  @Test("forgetting another Mac from its page during a visit gives the window back to the visit")
  func forgetAnotherDuringVisit() async throws {
    let (controller, close) = try await visiting(with: [work])
    defer { close() }
    controller.send(.main(.select(.mac("Work.local"))))
    let forget = try #require(controller.state.home.menu.macs["Work.local"]?.forgetEvent)
    controller.send(.settings(forget))
    await eventually { controller.state.home.everyMac.isEmpty }
    #expect(controller.state.front == .page)
    #expect(controller.state.bar?.name == "Studio")
  }

  @Test(
    "another Mac's page chosen over a visit's picture stays in front as the scene goes away and comes back soon",
    .enabled(if: Frame.pictureDecodes)
  )
  func asideOverPause() async throws {
    let studioKey = KeyHash.sample("Studio")
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    defer { close() }
    let controller = try await controller(
      paired: [work, PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)],
      nearby: { [] },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 2 }
    controller.send(.main(.open(id: "Studio.local")))
    try await host.showPicture()
    await eventually { controller.state.isOnStage }
    controller.send(.main(.select(.mac("Work.local"))))
    controller.enter(.background)
    controller.enter(.active)
    #expect(controller.stage?.visit.shown?.ended == false)
    #expect(controller.state.selected == .mac("Work.local"))
    #expect(!controller.state.isOnStage)
  }

  @Test("Show brings the visit back in front and puts the list away")
  func showBringsVisitBack() async throws {
    let work = PairedMac(name: "Work", address: "Work.local", key: KeyHash.sample("Work"), mayConnectHere: false)
    let (controller, close) = try await visiting(with: [work])
    defer { close() }
    controller.send(.goBack)
    controller.send(.columns(.both))
    controller.send(.main(.select(.mac("Work.local"))))
    controller.send(.goBack)
    #expect(controller.state.home.openNow?.id == "Studio.local")
    #expect(controller.state.bar == nil)
    controller.send(.showVisit)
    #expect(controller.state.front == .page)
    #expect(controller.state.bar?.name == "Studio")
    #expect(controller.state.columns == .page)
  }

  @Test("Show finds a visit no look lists")
  func showFindsUnlistedVisit() async throws {
    let (controller, _, close) = try await pairAgain(found: [])
    defer { close() }
    let message = try #require(controller.stage?.visit.shown?.chrome.message)
    controller.send(.main(.select(.mac("Work.local"))))
    controller.send(.goBack)
    #expect(controller.state.bar == nil)
    controller.send(.showVisit)
    #expect(controller.state.front == .page)
    #expect(controller.state.selected == .add)
    #expect(controller.state.stage == .message(message))
  }

  @Test("Disconnect lands on the home one column wide, and leaves the Mac's page beside the list with room for both")
  func disconnectLandsHome() async throws {
    let studioKey = KeyHash.sample("Studio")
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    defer { close() }
    let controller = try await controller(
      paired: [PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)],
      nearby: { [] },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 1 }
    controller.send(.main(.select(.mac("Studio.local"))))
    controller.send(.main(.open(id: "Studio.local")))
    try await host.showPicture()
    await eventually { controller.state.home.openNow != nil }
    await settle()
    controller.send(.main(.viewer(.leave)))
    #expect(controller.state.front == .list)
    #expect(controller.state.selected == .mac("Studio.local"))
    #expect(controller.state.home.openNow == nil)
  }

  @Test("Cancel on a visit opened from a Mac's page comes back to that page")
  func cancelFromPageLandsOnPage() async throws {
    let (viewer, _, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: KeyHash.sample("Studio"))
    defer { close() }
    let controller = try await controller(
      paired: [
        PairedMac(name: "Studio", address: "Studio.local", key: KeyHash.sample("Studio"), mayConnectHere: false)
      ],
      nearby: { [] },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 1 }
    controller.send(.main(.select(.mac("Studio.local"))))
    controller.send(.main(.open(id: "Studio.local")))
    controller.send(.main(.viewer(.leave)))
    #expect(controller.state.front == .page)
    #expect(controller.state.selected == .mac("Studio.local"))
  }

  @Test("Cancel on a visit opened from its row lands on the home")
  func cancelFromRowLandsHome() async throws {
    let (viewer, _, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: KeyHash.sample("Studio"))
    defer { close() }
    let controller = try await controller(
      paired: [
        PairedMac(name: "Studio", address: "Studio.local", key: KeyHash.sample("Studio"), mayConnectHere: false)
      ],
      nearby: { [] },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 1 }
    controller.send(.main(.open(id: "Studio.local")))
    #expect(controller.state.front == .page)
    controller.send(.main(.viewer(.leave)))
    #expect(controller.state.front == .list)
  }

  @Test("Cancel on a pairing begun in the sheet for adding a Mac comes back to the home")
  func cancelFromAddLandsHome() async throws {
    let (viewer, _, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: KeyHash.sample("Studio"))
    defer { close() }
    let controller = try await controller(
      nearby: { [FoundMac(name: "studio", address: "Studio.local", online: true)] },
      ask: { _, _, _ in .sharing(KeyHash.sample("Studio")) },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 1 }
    controller.send(.scan(.open))
    #expect(controller.state.scan != nil)
    controller.send(.main(.open(id: "Studio.local")))
    #expect(controller.state.selected == .mac("Studio.local"))
    #expect(controller.state.scan == nil)
    #expect(controller.state.front == .page)
    controller.send(.main(.viewer(.leave)))
    #expect(controller.stage?.visit.shown == nil)
    #expect(controller.state.front == .list)
  }

  @Test("with no paired Macs, once the list is read, the home is in front saying how to add one, nothing chosen")
  func homeInFrontWithNoMacs() async throws {
    let controller = try await controller(nearby: { [] })
    #expect(controller.state.front == .list)
    controller.enter(.active)
    await eventually { controller.state.home.empty != nil }
    #expect(controller.state.front == .list)
    #expect(controller.state.selected == nil)
    #expect(controller.state.stage == .ground)
  }

  @Test("Change opens Settings on its first page with the editor of this device's name by its card")
  func changeOpensTheDeviceEditor() async throws {
    let controller = try await controller(nearby: { [] })
    controller.send(.deviceName)
    #expect(controller.state.settings?.path == [])
    #expect(controller.state.settings?.deviceEditor?.shows(.thisMac, at: .onRow) == true)
    #expect(controller.state.settings?.device.name == "iPad")
  }

  @Test("this device's name typed in its editor shows on its card as it is typed, and Save keeps it as its name")
  func deviceNameSaved() async throws {
    let defaults = choices
    let controller = try await controller(defaults: defaults, nearby: { [] })
    controller.send(.openSettings)
    controller.send(.deviceName)
    controller.send(.settings(.editor(.name("Maya's iPad"))))
    #expect(controller.state.settings?.device.name == "Maya's iPad")
    controller.send(.settings(.editor(.save)))
    #expect(controller.state.settings?.deviceEditor == nil)
    #expect(MobilePreferences(defaults, kind: .iPad).name == "Maya's iPad")
    #expect(controller.state.settings?.device.name == "Maya's iPad")
  }

  @Test("Cancel in this device's editor puts its name back, and Reset gives back its own")
  func deviceNameCancelAndReset() async throws {
    let defaults = choices
    let controller = try await controller(defaults: defaults, nearby: { [] })
    controller.send(.deviceName)
    controller.send(.settings(.editor(.name("Desk"))))
    controller.send(.settings(.editor(.cancel)))
    #expect(controller.state.settings?.device.name == "iPad")
    #expect(MobilePreferences(defaults, kind: .iPad).name == nil)
    controller.send(.deviceName)
    controller.send(.settings(.editor(.name("Desk"))))
    controller.send(.settings(.editor(.save)))
    controller.send(.deviceName)
    controller.send(.settings(.editor(.reset)))
    controller.send(.settings(.editor(.save)))
    #expect(controller.state.settings?.device.name == "iPad")
    #expect(MobilePreferences(defaults, kind: .iPad).name == nil)
  }

  @Test("Settings keeps the pages the person opens, and opens on its first page again once closed")
  func settingsPages() async throws {
    let controller = try await controller(nearby: { [] })
    controller.send(.openSettings)
    #expect(controller.state.settings?.path == [])
    controller.send(.settingsPath([.section(.keyboard)]))
    #expect(controller.state.settings?.path == [.section(.keyboard)])
    controller.send(.closeSettings)
    #expect(controller.state.settings == nil)
    controller.send(.openSettings)
    #expect(controller.state.settings?.path == [])
  }

  @Test("going back from Keyboard lets go of a shortcut being recorded")
  func leavingKeyboardStopsRecording() async throws {
    let controller = try await controller(nearby: { [] })
    controller.send(.openSettings)
    controller.send(.settingsPath([.section(.keyboard)]))
    controller.send(.settings(.recordShortcut))
    #expect(controller.recorder.isRecording)
    controller.send(.settingsPath([]))
    #expect(!controller.recorder.isRecording)
  }

  @Test("Esc is not Settings' to close while the control shortcut is recorded or a Mac's name is changed")
  func escapeEndsWhatIsUnderWay() async throws {
    let controller = try await twoPaired()
    controller.send(.openSettings)
    #expect(controller.state.settings?.closesOnEscape == true)
    controller.send(.settingsPath([.section(.keyboard)]))
    controller.send(.settings(.recordShortcut))
    #expect(controller.state.settings?.closesOnEscape == false)
    controller.send(.settings(.recordShortcut))
    #expect(controller.state.settings?.closesOnEscape == true)
    let studio = try #require(controller.state.settings?.macs.list.macs.first { $0.name == "Studio" })
    controller.send(.editMac(studio.id))
    #expect(controller.state.settings?.closesOnEscape == false)
    controller.send(.settings(.editor(.cancel)))
    #expect(controller.state.settings?.closesOnEscape == true)
  }

  @Test("Add a Mac in Settings closes it and opens the sheet for adding a Mac")
  func addMacFromSettings() async throws {
    let controller = try await twoPaired()
    controller.send(.main(.select(.mac("Studio.local"))))
    controller.send(.openSettings)
    controller.send(.settingsPath([.section(.macs)]))
    controller.send(.addMac)
    #expect(controller.state.settings == nil)
    #expect(controller.state.scan != nil)
    #expect(controller.state.selected == .mac("Studio.local"))
  }

  @Test("Forget on a Mac's page goes back to Macs, where the Mac leaves once forgotten")
  func forgetGoesBack() async throws {
    let controller = try await twoPaired()
    controller.send(.openSettings)
    let studio = try #require(controller.state.settings?.macs.list.macs.first { $0.name == "Studio" })
    controller.send(.settingsPath([.section(.macs), .mac(studio.id)]))
    controller.send(.settings(.forgetOpened(studio.id)))
    #expect(controller.state.settings?.path == [.section(.macs)])
    await eventually { controller.state.settings?.macs.list.macs.count == 1 }
    #expect(controller.state.settings?.macs.list.macs.map(\.name) == ["Work"])
  }

  @Test("Save Energy turned off on Settings' Picture page is kept, and the stats switch the page lacks changes nothing")
  func saveEnergyFromSettings() async throws {
    let defaults = choices
    let controller = try await controller(defaults: defaults, nearby: { [] })
    controller.send(.openSettings)
    let before = controller.state
    controller.send(.settings(.picture(.showStats(true))))
    #expect(controller.state == before)
    controller.send(.settings(.picture(.saveEnergy(false))))
    #expect(!MobilePreferences(defaults, kind: .iPad).saveEnergy)
    #expect(controller.state.settings?.picture.saveEnergy?.isOn == false)
    controller.send(.settings(.picture(.saveEnergy(true))))
    #expect(MobilePreferences(defaults, kind: .iPad).saveEnergy)
  }

  @Test("Save Energy turned off is kept, and shows on Settings' Picture page and its row")
  func saveEnergyTurnedOff() async throws {
    let defaults = choices
    let controller = try await controller(defaults: defaults, nearby: { [] })
    controller.send(.openSettings)
    #expect(controller.state.settings?.picture.saveEnergy?.isOn == true)
    controller.send(.saveEnergy(false))
    #expect(!MobilePreferences(defaults, kind: .iPad).saveEnergy)
    #expect(controller.state.settings?.picture.saveEnergy?.isOn == false)
    let picture = controller.state.settings?.sections
      .joined()
      .first { $0.section == .picture }
    #expect(picture?.value == "Off")
    // With no visit there is no mark, so its card never shows.
    controller.send(.openSaving)
    #expect(controller.state.savingCard == nil)
  }

  @Test(
    "while the saving card is open nothing goes to the Mac, the stage takes no key, and the keys row stays, dimmed",
    .enabled(if: Frame.pictureDecodes)
  )
  func savingCardCoversStage() async throws {
    let script = SignalScript()
    script.say { $0.lowPowerMode = true }
    let (controller, close) = try await controlling(signals: script.signals)
    defer { close() }
    let input = try #require(controller.stage?.pane.input)
    await eventually { controller.state.bar?.saving != nil }
    #expect(controller.state.keys?.isEnabled == true)
    controller.send(.openSaving)
    #expect(controller.state.savingCard != nil)
    await eventually { !input.controlling }
    #expect(!input.takesKeys)
    #expect(controller.state.keys?.isEnabled == false)
    controller.send(.closeSaving)
    #expect(controller.state.savingCard == nil)
    await eventually { input.controlling }
    #expect(input.takesKeys)
    #expect(controller.state.keys?.isEnabled == true)
  }

  @Test(
    "as the mark goes, its card shuts and control comes back, and the card stays shut as the mark comes again",
    .enabled(if: Frame.pictureDecodes)
  )
  func savingCardShutsWithMark() async throws {
    let script = SignalScript()
    script.say { $0.lowPowerMode = true }
    let (controller, close) = try await controlling(signals: script.signals)
    defer { close() }
    let input = try #require(controller.stage?.pane.input)
    await eventually { controller.state.bar?.saving != nil }
    controller.send(.openSaving)
    await eventually { !input.controlling }
    script.say { $0.lowPowerMode = false }
    await eventually { controller.state.bar?.saving == nil }
    await eventually { input.controlling }
    #expect(controller.state.savingCard == nil)
    script.say { $0.lowPowerMode = true }
    await eventually { controller.state.bar?.saving != nil }
    #expect(controller.state.savingCard == nil)
    #expect(input.controlling)
  }

  @Test(
    "asked for while there is no mark, the saving card stays shut and control never stops",
    .enabled(if: Frame.pictureDecodes)
  )
  func savingCardNeedsMark() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let input = try #require(controller.stage?.pane.input)
    let stops = Recorder<Bool>()
    input.follow(for: stops, StageFollower(controlChanged: { stops.record($0) }))
    controller.send(.openSaving)
    await settle()
    #expect(controller.state.savingCard == nil)
    #expect(stops.all.isEmpty)
  }

  @Test(
    "with Never the keys row hides while controlling, and words dictated still wait in sight with Send",
    .enabled(if: Frame.pictureDecodes)
  )
  func showKeysNever() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let input = try #require(controller.stage?.pane.input)
    #expect(controller.state.keys != nil)
    controller.send(.showKeys(2))
    #expect(controller.state.keys == nil)
    input.dictating(true)
    input.type("hello")
    #expect(controller.state.keys == nil)
    #expect(controller.state.strip?.waiting == "hello")
  }

  @Test(
    "in the background the typing row hides what waits, keeping its room, and shows it again on the way back",
    .enabled(if: Frame.pictureDecodes)
  )
  func backgroundVeilsTyping() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let input = try #require(controller.stage?.pane.input)
    input.dictating(true)
    input.type("hello")
    controller.enter(.background)
    #expect(controller.state.strip?.veiled == true)
    #expect(controller.state.strip?.waiting == "hello")
    controller.enter(.inactive)
    #expect(controller.state.strip?.veiled == false)
  }

  @Test(
    "a press on the picture puts away the list of Macs over it, and leaves Settings open where it covers the picture",
    .enabled(if: Frame.pictureDecodes)
  )
  func pressUncoversOnlyTheList() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let input = try #require(controller.stage?.pane.input)
    let picture = CGSize(width: 1000, height: 500)
    controller.send(.columns(.both))
    await eventually { !input.controlling }
    input.tap(Click.primary, at: CGPoint(x: 100, y: 100), in: picture, time: .zero)
    #expect(controller.state.columns == .page)
    await eventually { input.controlling }
    controller.send(.openSettings)
    await eventually { !input.controlling }
    input.tap(Click.primary, at: CGPoint(x: 100, y: 100), in: picture, time: .zero)
    #expect(controller.state.settings != nil)
  }

  @Test("Pointing chosen in Settings › Touch is kept for every Mac with no pick, and shows on Touch's row")
  func pointingChosen() async throws {
    let defaults = choices
    let controller = try await controller(defaults: defaults, nearby: { [] })
    controller.send(.openSettings)
    controller.send(.pointing(2))
    #expect(MobilePreferences(defaults, kind: .iPad).pointingDefault == nil)
    let touch = controller.state.settings?.sections
      .joined()
      .first { $0.section == .touch }
    #expect(touch?.value == "Automatically")
  }

  @Test("Pointing on a Mac's page sets the way for that Mac alone, and Default gives it back to Settings › Touch")
  func macPointing() async throws {
    let defaults = choices
    let controller = try await twoPaired(defaults: defaults)
    controller.send(.openSettings)
    let studio = try #require(controller.state.settings?.macs.list.macs.first { $0.name == "Studio" })
    controller.send(.macPointing(studio.id, 2))
    #expect(controller.state.settings?.macs.pointing[studio.id]?.chosen == 2)
    let picked = MobilePreferences(defaults, kind: .iPad)
    #expect(picked.pointing == [studio.id: .touch])
    #expect(picked.pointingDefault == .trackpad)
    controller.send(.macPointing(studio.id, 0))
    #expect(controller.state.settings?.macs.pointing[studio.id]?.chosen == 0)
    let kept = MobilePreferences(defaults, kind: .iPad)
    #expect(kept.pointing.isEmpty)
  }

  @Test("a Mac renamed on its page in Settings shows its new name everywhere as it is typed, and Save keeps it")
  func renameAndSave() async throws {
    let defaults = choices
    let controller = try await twoPaired(defaults: defaults)
    controller.send(.openSettings)
    let studio = try #require(controller.state.settings?.macs.list.macs.first { $0.name == "Studio" })
    controller.send(.settingsPath([.section(.macs), .mac(studio.id)]))
    controller.send(.editMac(studio.id))
    #expect(controller.state.settings?.macs.editor?.shows(.mac(studio.id), at: .onPage) == true)
    controller.send(.settings(.editor(.name("Desk"))))
    controller.send(.settings(.editor(.icon(.iMac))))
    let names = controller.state.home.everyMac.map(\.summary.name)
    #expect(names.contains("Desk"))
    #expect(controller.state.settings?.macs.mac(studio.id)?.symbol == MacIcon.iMac.symbol)
    controller.send(.settings(.editor(.save)))
    #expect(controller.state.settings?.macs.editor == nil)
    let kept = MobilePreferences(defaults, kind: .iPad)
    #expect(kept.macLooks.look(studio.id) == MacLook(name: "Desk", icon: .iMac))
  }

  @Test("Cancel in a Mac's editor puts its name and icon back")
  func renameAndCancel() async throws {
    let controller = try await twoPaired()
    controller.send(.openSettings)
    let studio = try #require(controller.state.settings?.macs.list.macs.first { $0.name == "Studio" })
    controller.send(.editMac(studio.id))
    controller.send(.settings(.editor(.name("Desk"))))
    controller.send(.settings(.editor(.cancel)))
    #expect(controller.state.settings?.macs.mac(studio.id)?.name == "Studio")
    #expect(controller.state.settings?.macs.editor == nil)
  }

  @Test("Rename… in a paired Mac's row's menu opens the editor beside the row, and Save keeps the name")
  func renameFromRow() async throws {
    let defaults = choices
    let controller = try await twoPaired(defaults: defaults)
    controller.send(.main(.edit(.mac("Studio.local"), .onRow)))
    #expect(controller.state.home.editor?.shows(.mac("Studio.local"), at: .onRow) == true)
    #expect(controller.state.settings == nil)
    controller.send(.settings(.editor(.name("Desk"))))
    #expect(controller.state.home.everyMac.map(\.summary.name) == ["Work", "Desk"])
    controller.send(.settings(.editor(.save)))
    #expect(controller.state.home.editor == nil)
    let kept = MobilePreferences(defaults, kind: .iPad)
    #expect(kept.macLooks.look(ListedMac.choiceID(key: KeyHash.sample("Studio"))) == MacLook(name: "Desk"))
  }

  @Test(
    "the pencil on a paired Mac's page opens the editor there, which Settings over the page takes, and Save keeps it"
  )
  func renameFromPage() async throws {
    let defaults = choices
    let controller = try await twoPaired(defaults: defaults)
    controller.send(.main(.select(.mac("Studio.local"))))
    controller.send(.main(.edit(.mac("Studio.local"), .onPage)))
    let editor = pageEditor(controller)
    #expect(editor?.shows(.mac("Studio.local"), at: .onPage) == true)
    controller.send(.main(.editor(.name("Desk"))))
    #expect(controller.state.home.everyMac.map(\.summary.name) == ["Work", "Desk"])
    controller.send(.main(.editor(.save)))
    #expect(pageEditor(controller) == nil)
    let kept = MobilePreferences(defaults, kind: .iPad)
    #expect(kept.macLooks.look(ListedMac.choiceID(key: KeyHash.sample("Studio"))) == MacLook(name: "Desk"))
    controller.send(.openSettings)
    let studio = try #require(controller.state.settings?.macs.list.macs.first { $0.name == "Desk" })
    controller.send(.editMac(studio.id))
    #expect(controller.state.settings?.macs.editor != nil)
    #expect(pageEditor(controller) == nil)
  }

  @Test("Forget in a row's menu forgets the Mac, and one that fails opens Settings on Macs, which says why")
  func forgetFromRow() async throws {
    let (keeping, refuse) = Self.refusingKeeping()
    let controller = try await twoPaired(keeping: keeping)
    let menu = controller.state.home.menu
    let work = try #require(menu.macs["Work.local"]?.forgetEvent)
    controller.send(.settings(work))
    await eventually { controller.state.home.everyMac.map(\.summary.name) == ["Studio"] }
    #expect(controller.state.settings == nil)
    refuse()
    let studio = try #require(menu.macs["Studio.local"]?.forgetEvent)
    controller.send(.settings(studio))
    await eventually { controller.state.settings != nil }
    #expect(controller.state.settings?.path == [.section(.macs)])
    #expect(controller.state.settings?.macs.list.footnote == LinkError.pairedMacsUnsaved.description)
    #expect(controller.state.home.everyMac.map(\.summary.name) == ["Studio"])
  }

  @Test("closing Settings keeps the name being changed in a Mac's editor, as it shows")
  func closingKeepsDraft() async throws {
    let defaults = choices
    let controller = try await twoPaired(defaults: defaults)
    controller.send(.openSettings)
    let studio = try #require(controller.state.settings?.macs.list.macs.first { $0.name == "Studio" })
    controller.send(.editMac(studio.id))
    controller.send(.settings(.editor(.name("Desk"))))
    controller.send(.closeSettings)
    #expect(controller.state.settings == nil)
    let kept = MobilePreferences(defaults, kind: .iPad)
    #expect(kept.macLooks.look(studio.id) == MacLook(name: "Desk"))
    #expect(controller.state.home.everyMac.map(\.summary.name) == ["Work", "Desk"])
  }

  @Test("starting to change a second Mac keeps the first one's name as it shows")
  func secondEditKeepsFirst() async throws {
    let defaults = choices
    let controller = try await twoPaired(defaults: defaults)
    controller.send(.openSettings)
    let macs = try #require(controller.state.settings?.macs.list.macs)
    let studio = try #require(macs.first { $0.name == "Studio" })
    let work = try #require(macs.first { $0.name == "Work" })
    controller.send(.editMac(studio.id))
    controller.send(.settings(.editor(.name("Desk"))))
    controller.send(.editMac(work.id))
    let kept = MobilePreferences(defaults, kind: .iPad)
    #expect(kept.macLooks.look(studio.id) == MacLook(name: "Desk"))
    #expect(controller.state.settings?.macs.editor?.shows(.mac(work.id), at: .onPage) == true)
  }

  @Test("a Forget that fails says why under the paired Macs, and the Mac stays")
  func failedForgetShowsWhy() async throws {
    let (keeping, refuse) = Self.refusingKeeping()
    let controller = try await twoPaired(keeping: keeping)
    controller.send(.openSettings)
    let studio = try #require(controller.state.settings?.macs.list.macs.first { $0.name == "Studio" })
    controller.send(.settingsPath([.section(.macs), .mac(studio.id)]))
    refuse()
    controller.send(.settings(.forgetOpened(studio.id)))
    await eventually { controller.state.settings?.macs.list.footnote != nil }
    #expect(controller.state.settings?.macs.list.footnote == LinkError.pairedMacsUnsaved.description)
    #expect(controller.state.settings?.path == [.section(.macs)])
    #expect(controller.state.settings?.macs.list.macs.map(\.name) == ["Work", "Studio"])
  }

  @Test("Pointing chosen on a Mac's page shows on its page in Settings too, as the two are one choice")
  func pagePointingIsSettings() async throws {
    let controller = try await twoPaired()
    controller.send(.main(.select(.mac("Studio.local"))))
    guard case .mac(let before) = controller.state.stage, let facts = before.facts else {
      Issue.record("Studio's facts didn't show")
      return
    }
    controller.send(.macPointing(facts.id, 1))
    guard case .mac(let after) = controller.state.stage else {
      Issue.record("Studio's page didn't show")
      return
    }
    #expect(after.facts?.pointing.chosen == 1)
    controller.send(.openSettings)
    #expect(controller.state.settings?.macs.pointing[facts.id]?.chosen == 1)
  }

  @Test("Forget on a Mac's page asks as its row does, and gives the window back to the home")
  func forgetFromPage() async throws {
    let controller = try await twoPaired()
    controller.send(.main(.select(.mac("Studio.local"))))
    guard case .mac(let shown) = controller.state.stage, let links = shown.links else {
      Issue.record("Studio's links didn't show")
      return
    }
    #expect(links.mac == controller.state.home.menu.macs["Studio.local"])
    #expect(controller.state.front == .page)
    controller.send(.settings(try #require(links.mac.forgetEvent)))
    await eventually { controller.state.home.everyMac.map(\.summary.name) == ["Work"] }
    #expect(controller.state.front == .list)
  }

  @Test("forgetting a Mac forgets the name chosen for it")
  func forgetForgetsLook() async throws {
    let defaults = choices
    let controller = try await twoPaired(defaults: defaults)
    controller.send(.openSettings)
    let studio = try #require(controller.state.settings?.macs.list.macs.first { $0.name == "Studio" })
    controller.send(.editMac(studio.id))
    controller.send(.settings(.editor(.name("Desk"))))
    controller.send(.settings(.editor(.save)))
    controller.send(.settings(.forgetOpened(studio.id)))
    await eventually { controller.state.settings?.macs.list.macs.count == 1 }
    let kept = MobilePreferences(defaults, kind: .iPad)
    #expect(kept.macLooks.look(studio.id) == MacLook())
  }

  @Test("forgetting a Mac forgets the way fingers point on it, and leaves another Mac's")
  func forgetForgetsPointing() async throws {
    let defaults = choices
    let studio = ListedMac.choiceID(key: KeyHash.sample("Studio"))
    let work = ListedMac.choiceID(key: KeyHash.sample("Work"))
    let picked = MobilePreferences(defaults, kind: .iPad)
    picked.pointing = [studio: .trackpad, "Studio.local": .trackpad, work: .touch]
    let controller = try await twoPaired(defaults: defaults)
    controller.send(.settings(.forgetOpened(studio)))
    await eventually { controller.state.home.everyMac.count == 1 }
    let kept = MobilePreferences(defaults, kind: .iPad)
    #expect(kept.pointing == [work: .touch])
  }

  @Test("Forget clears a Mac's kept zooms, and leaves another Mac's")
  func forgetForgetsZooms() async throws {
    let defaults = choices
    let studio = ListedMac.choiceID(key: KeyHash.sample("Studio"))
    let work = ListedMac.choiceID(key: KeyHash.sample("Work"))
    let kept = KeptZoom(zoom: 1, middle: CGPoint(x: 0.5, y: 0.5))
    let picked = MobilePreferences(defaults, kind: .iPad)
    picked.zooms = [studio: ["1": kept], "Studio.local": ["1": kept], work: ["1": kept]]
    let controller = try await twoPaired(defaults: defaults)
    controller.send(.settings(.forgetOpened(studio)))
    await eventually { controller.state.home.everyMac.count == 1 }
    #expect(MobilePreferences(defaults, kind: .iPad).zooms == [work: ["1": kept]])
  }

  @Test(
    "forgetting the Mac being visited, zoomed in and typing in Line, keeps neither its zoom nor its Line",
    .enabled(if: Frame.pictureDecodes)
  )
  func forgetVisitedKeepsNoZoom() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let pane = try #require(controller.stage?.pane)
    let shown = try #require(controller.stage?.visit.shown)
    pane.zoomed(to: .zoomed(1), middle: CGPoint(x: 0.3, y: 0.3))
    controller.send(.strip(.line(true)))
    let before = MobilePreferences(choices, kind: .iPad)
    #expect(before.lines.contains(shown.choiceID))
    controller.send(.settings(.forgetOpened(shown.choiceID)))
    await eventually { controller.state.home.everyMac.isEmpty }
    await eventually { controller.stage?.visit.shown == nil }
    await settle()
    let kept = MobilePreferences(choices, kind: .iPad)
    #expect(kept.zooms[shown.choiceID] == nil)
    #expect(kept.zooms["Studio.local"] == nil)
    #expect(!kept.lines.contains(shown.choiceID))
  }

  @Test("forgetting the Mac being visited ends the visit, and forgetting another leaves it")
  func forgetEndsItsVisit() async throws {
    let (controller, _, close) = try await pairFound()
    defer { close() }
    let clock = try #require(controller.clock as? ManualClock)
    controller.send(.settings(.forgetOpened(ListedMac.choiceID(key: KeyHash.sample("Work")))))
    // The pairing's own waits pass on the test's clock.
    await eventually {
      clock.advance(by: .milliseconds(100))
      return Array(controller.state.home.menu.macs.keys) == ["Studio.local"]
    }
    #expect(controller.stage?.visit.shown != nil)
    controller.send(.settings(.forgetOpened(ListedMac.choiceID(key: KeyHash.sample("Studio")))))
    await eventually { controller.stage?.visit.shown == nil }
    #expect(controller.state.bar == nil)
  }

  @Test(
    "Add a Mac chosen from the list during a visit opens its sheet over it, and the Mac's row brings the visit back",
    .enabled(if: Frame.pictureDecodes)
  )
  func addDuringVisit() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    #expect(controller.state.keys != nil)
    controller.send(.goBack)
    controller.send(.main(.select(.add)))
    #expect(controller.state.scan != nil)
    #expect(controller.state.front == .list)
    #expect(controller.stage?.visit.shown?.ended == false)
    controller.send(.scan(.cancel))
    #expect(controller.state.scan == nil)
    #expect(controller.stage?.visit.shown?.ended == false)
    controller.send(.main(.select(.mac("Studio.local"))))
    #expect(controller.state.stage == .picture)
    #expect(controller.state.isOnStage)
    #expect(controller.state.front == .page)
    #expect(controller.state.keys != nil)
  }

  @Test(
    "Add a Mac in Settings during a visit closes Settings and opens the sheet for adding a Mac, the visit going on",
    .enabled(if: Frame.pictureDecodes)
  )
  func addFromSettingsDuringVisit() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let input = try #require(controller.stage?.pane.input)
    controller.send(.openSettings)
    controller.send(.addMac)
    #expect(controller.state.settings == nil)
    #expect(controller.state.scan != nil)
    #expect(controller.stage?.visit.shown?.ended == false)
    // The sheet covers the picture, so nothing goes to the Mac under it.
    await settle()
    #expect(!input.controlling)
  }

  @Test(
    "another Mac chosen during a visit shows its page, the visit going on, and only its Open lets the visit go",
    .enabled(if: Frame.pictureDecodes)
  )
  func anotherMacDuringVisit() async throws {
    let studioKey = KeyHash.sample("Studio")
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    defer { close() }
    let controller = try await controller(
      paired: [
        PairedMac(name: "Work", address: "Work.local", key: KeyHash.sample("Work"), mayConnectHere: false),
        PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false),
      ],
      nearby: { [] },
      dial: { address, _, _, _, _ throws(LinkError) in
        guard address == "Studio.local" else {
          throw .closed
        }
        return viewer
      }
    )
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 2 }
    controller.send(.main(.open(id: "Studio.local")))
    try await host.showPicture()
    await eventually { controller.state.isOnStage }
    controller.send(.main(.select(.mac("Work.local"))))
    guard case .mac(let shown) = controller.state.stage else {
      Issue.record("Work's page didn't show")
      return
    }
    #expect(shown.page.name == "Work")
    #expect(!controller.state.isOnStage)
    #expect(controller.stage?.visit.shown?.address == "Studio.local")
    #expect(controller.stage?.visit.shown?.ended == false)
    controller.send(.main(.open(id: "Work.local")))
    #expect(controller.stage?.visit.shown?.address == "Work.local")
  }

  @Test(
    "the still is wanted only while the view says the card is in sight",
    .enabled(if: Frame.pictureDecodes)
  )
  func stillWantedInSight() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let still = try #require(controller.stage?.pane.still)
    await settle()
    #expect(still.beat == nil)
    controller.send(.cardInSight(true))
    await eventually { still.beat == HomeLive.beat }
    controller.send(.cardInSight(false))
    await eventually { still.beat == nil }
  }

  @Test(
    "no still is made under Settings or in a scene that isn't active, and one is again once they are over",
    .enabled(if: Frame.pictureDecodes)
  )
  func stillWaitsUnderSheet() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let still = try #require(controller.stage?.pane.still)
    controller.send(.cardInSight(true))
    await eventually { still.beat == HomeLive.beat }
    controller.send(.openSettings)
    await eventually { still.beat == nil }
    controller.send(.closeSettings)
    await eventually { still.beat == HomeLive.beat }
    controller.enter(.inactive)
    await eventually { still.beat == nil }
    controller.enter(.active)
    await eventually { still.beat == HomeLive.beat }
  }

  @Test("while the device saves the card's stills come at the slower beat", .enabled(if: Frame.pictureDecodes))
  func stillSlowerWhileSaving() async throws {
    let script = SignalScript()
    script.say { $0.lowPowerMode = true }
    let (controller, close) = try await controlling(signals: script.signals)
    defer { close() }
    let still = try #require(controller.stage?.pane.still)
    await eventually { controller.state.bar?.saving != nil }
    controller.send(.cardInSight(true))
    await eventually { still.beat == HomeLive.savingBeat }
  }

  @Test("with no visit open no still is wanted, whatever the view says", .enabled(if: Frame.pictureDecodes))
  func noStillWithoutVisit() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let still = try #require(controller.stage?.pane.still)
    controller.send(.cardInSight(true))
    await eventually { still.beat == HomeLive.beat }
    controller.send(.main(.viewer(.leave)))
    await eventually { still.beat == nil }
    #expect(controller.state.home.openNow == nil)
    #expect(still.layer.contents == nil)
  }

  // Work, paired and listed first.
  private let work = PairedMac(name: "Work", address: "Work.local", key: KeyHash.sample("Work"), mayConnectHere: false)

  // Studio is paired, after `others`, and visited: it let this device in and says its screen can't be recorded, so
  // the visit shows that at once, with no picture to draw. For what holds of any visit under way. The other Macs can't
  // be reached.
  private func visiting(with others: [PairedMac] = []) async throws -> (MobileController, @Sendable () -> Void) {
    let studioKey = KeyHash.sample("Studio")
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    let controller = try await controller(
      paired: others + [PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)],
      nearby: { [] },
      dial: { address, _, _, _, _ throws(LinkError) in
        guard address == "Studio.local" else {
          throw .closed
        }
        return viewer
      }
    )
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == others.count + 1 }
    controller.send(.main(.open(id: "Studio.local")))
    try await host.letIn()
    try await host.control.send(.notice(.screenRecordingOff))
    await eventually { controller.stage?.visit.shown?.chrome.message?.isBusy == false }
    return (controller, close)
  }

  // Studio is paired and visited, its picture drawn, in a key window; the person controls it and asked for the keys
  // row, with sent files placed. The device says what `signals` do.
  private func controlling(
    signals: DeviceSignals = .cool,
    kind: DeviceKind = .iPad
  ) async throws -> (MobileController, @Sendable () -> Void) {
    let studioKey = KeyHash.sample("Studio")
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    let controller = try await controller(
      paired: [PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)],
      nearby: { [] },
      dial: { _, _, _, _, _ in viewer },
      signals: signals,
      kind: kind
    )
    controller.preferences.sentFiles = .place
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 1 }
    controller.send(.main(.open(id: "Studio.local")))
    try await host.showPicture()
    await eventually { controller.state.isOnStage }
    let input = try #require(controller.stage?.pane.input)
    input.keyChanged(true, for: input)
    controller.send(.toggleKeys)
    controller.send(.toggleControl)
    await eventually { input.controlling }
    return (controller, close)
  }

  // Studio is paired and visited, its picture drawn, in a key window; the person watches it and asked for the keys row,
  // with sent files going as `sent`. Studio says it keeps files sent so when `keeps`, and otherwise answers nothing of
  // it.
  private func watching(
    keeps: Bool = false,
    sent: SentFiles = .save
  ) async throws -> (MobileController, EchoLink.Link, @Sendable () -> Void) {
    let studioKey = KeyHash.sample("Studio")
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    let controller = try await controller(
      paired: [PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)],
      nearby: { [] },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.preferences.sentFiles = sent
    controller.enter(.active)
    await untilObserved { controller.state.home.everyMac.count == 1 }
    controller.send(.main(.open(id: "Studio.local")))
    try await host.welcome()
    if keeps {
      // Welcomed again as it lets the viewer in, before it says anything else, as a Mac that reads the ask is.
      try await host.welcomeAgain()
      while try await host.control.receive() != .keepsSentFilesWanted(KeepsSentFilesWanted()) {}
      try await host.control.send(.keepsSentFiles(KeepsSentFiles()))
    }
    try await host.startPicture()
    try await host.video.send(.picture())
    host.answer()
    await untilObserved { controller.state.isOnStage }
    let input = try #require(controller.stage?.pane.input)
    input.keyChanged(true, for: input)
    controller.send(.toggleKeys)
    await untilObserved { controller.stage?.visit.shown?.chrome.hasPicture == true }
    return (controller, host, close)
  }

  // Send Files run from the palette over the visit, its picker up.
  private func pickFiles(_ controller: MobileController) throws {
    controller.send(.openPalette)
    controller.send(.palette(.appeared))
    controller.send(.palette(.run(.sendFiles)))
    controller.send(.palette(.dismissed))
    try #require(controller.picking == .files)
  }

  // A file of a few bytes on this device, in a folder of its own.
  private static func notes() throws -> URL {
    let folder = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let file = folder.appending(path: "Notes.txt")
    try Data("notes".utf8)
      .write(to: file)
    return file
  }

  // A controlled visit to Studio, whose Mac lists two displays, shows the first, and answers each viewport told; sent
  // files are placed.
  private func controllingTwoDisplays() async throws -> (MobileController, @Sendable () -> Void) {
    let studioKey = KeyHash.sample("Studio")
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    let controller = try await controller(
      paired: [PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)],
      nearby: { [] },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.preferences.sentFiles = .place
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 1 }
    controller.send(.main(.open(id: "Studio.local")))
    let displays = [1, 2].map { id in
      DisplayInfo(id: id, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)
    }
    try await StartingMac(host)
      .letIn(showing: displays)
    await eventually { controller.stage?.pane.shape != nil }
    controller.stage?.pane.resize(CGSize(width: 64, height: 64), window: CGSize(width: 32, height: 32))
    await eventually { controller.stage?.visit.place != nil }
    let input = try #require(controller.stage?.pane.input)
    input.keyChanged(true, for: input)
    controller.send(.toggleKeys)
    controller.send(.toggleControl)
    await eventually { input.controlling }
    return (controller, close)
  }

  // The editor on the page shown beside the Macs, if any.
  private func pageEditor(_ controller: MobileController) -> MacEditorState? {
    guard case .mac(let shown) = controller.state.stage else {
      return nil
    }
    return shown.page.editor
  }

  // Work and Studio are paired and listed, in that order, with neither chosen yet unless a kept choice says one is.
  private func twoPaired(
    choice: MobileChoice? = nil,
    defaults: PreferenceStore? = nil,
    keeping: ListKeeping = .unsaved()
  ) async throws -> MobileController {
    let controller = try await controller(
      paired: [
        PairedMac(name: "Work", address: "Work.local", key: KeyHash.sample("Work"), mayConnectHere: false),
        PairedMac(name: "Studio", address: "Studio.local", key: KeyHash.sample("Studio"), mayConnectHere: false),
      ],
      choice: choice,
      defaults: defaults,
      keeping: keeping,
      nearby: { [] }
    )
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 2 }
    return controller
  }

  // A place for the paired Macs that keeps nothing new once told to refuse, as when the Keychain does.
  private static func refusingKeeping() -> (keeping: ListKeeping, refuse: @Sendable () -> Void) {
    let kept = ListKeeping.unsaved()
    let refuses = Mutex(false)
    let keeping = ListKeeping(read: kept.read) { data throws(LinkError) in
      guard !refuses.withLock({ $0 }) else {
        throw .pairedMacsUnsaved
      }
      try kept.write(data)
    }
    return (keeping, { refuses.withLock { $0 = true } })
  }

  // Work is paired and listed first. Studio, found sharing under its host's name, is paired from its row and has let
  // this iPad in; it is open here and has a paired Mac's menu once the paired list was read again.
  private func pairFound() async throws -> (MobileController, EchoLink.Link, @Sendable () -> Void) {
    let studioKey = KeyHash.sample("Studio")
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studioKey)
    let controller = try await controller(
      paired: [PairedMac(name: "Work", address: "Work.local", key: KeyHash.sample("Work"), mayConnectHere: false)],
      nearby: { [FoundMac(name: "studio", address: "Studio.local", online: true)] },
      ask: { address, _, _ in address == "Studio.local" ? .sharing(studioKey) : .noAnswer },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 2 }
    controller.send(.main(.open(id: "Studio.local")))
    try await host.pairByHand()
    await controller.matchCodes()
    try await host.control.send(.pairResult(PairResult(allowed: true)))
    try await host.welcomeAgain()
    host.answer()
    await eventually { controller.state.home.menu.macs["Studio.local"] != nil }
    return (controller, host, close)
  }

  // Work is paired and listed first. Studio, paired too, answers with another key, as after Echo was installed there
  // again. Opened from its row, it was paired again: its old key is forgotten, so its row reads the name it was found
  // under, or is no longer listed when no look found it, and its visit waits for the person to compare the code.
  private func pairAgain(
    found: [FoundMac] = [FoundMac(name: "studio", address: "Studio.local", online: true)]
  ) async throws -> (MobileController, EchoLink.Link, @Sendable () -> Void) {
    let newKey = KeyHash.sample("Studio again")
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: newKey)
    let controller = try await controller(
      paired: [
        PairedMac(name: "Work", address: "Work.local", key: KeyHash.sample("Work"), mayConnectHere: false),
        PairedMac(name: "Studio", address: "Studio.local", key: KeyHash.sample("Studio"), mayConnectHere: false),
      ],
      nearby: { found },
      ask: { address, _, _ in address == "Studio.local" ? .sharing(newKey) : .noAnswer },
      dial: { _, _, _, expecting, _ throws(LinkError) in
        guard expecting == nil else {
          throw .otherKey("Studio")
        }
        return viewer
      }
    )
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.last?.summary.dot == .caution }
    controller.send(.main(.open(id: "Studio.local")))
    await eventually { controller.stage?.visit.shown?.chrome.message?.secondary?.event == .pairAgain }
    controller.send(.main(.viewer(.pairAgain)))
    await eventually { controller.state.home.everyMac.map(\.summary.name) == ["Work"] + found.map(\.name) }
    try await host.pairByHand()
    await eventually { controller.stage?.visit.shown?.chrome.message?.action?.event == .codesMatch }
    return (controller, host, close)
  }
}
