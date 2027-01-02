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
  // What VoiceOver was told to say.
  private let said = Told<String>()

  // HID usages and `UIKeyModifierFlags`' bits, as UIKit gives them.
  private static let aUsage = 0x04
  private static let kUsage = 0x0E
  private static let controlFlag = 1 << 18
  private static let commandFlag = 1 << 20

  private let pairedStudio = PairedMac(
    name: "Studio",
    address: "Studio.local",
    key: KeyHash.sample("Studio"),
    mayConnectHere: false
  )

  private func studioPair() -> (EchoLink.Link, EchoLink.Link, @Sendable () -> Void) {
    Link.memoryPair(viewer: KeyHash.sample("iPad"), host: pairedStudio.key)
  }

  private func studioController(
    over viewer: EchoLink.Link,
    beside others: [PairedMac] = [],
    signals: DeviceSignals = .cool,
    kind: DeviceKind = .iPad
  ) async throws -> MobileController {
    try await controller(
      paired: others + [pairedStudio],
      dial: { _, _, _, _, _ in viewer },
      signals: signals,
      kind: kind
    )
  }

  private func counting(
    _ looks: Recorder<Int>,
    dial: @escaping ViewerSession.Dial = { _, _, _, _, _ in throw .closed }
  ) async throws -> MobileController {
    try await controller(
      nearby: {
        looks.record(1)
        return []
      },
      dial: dial
    )
  }

  private func controller(
    paired: [PairedMac] = [],
    choice: MobileChoice? = nil,
    defaults: PreferenceStore? = nil,
    keeping: ListKeeping = .unsaved(),
    nearby: @escaping @Sendable () async -> [FoundMac] = { [] },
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
    let preferences = MobilePreferences.introduced(defaults ?? choices, kind: kind)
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
      seams: .test(
        clock: clock,
        dial: dial,
        signals: signals,
        announce: { [said] in said.record($0) },
        openSettings: openSettings
      )
    )
  }

  @Test("an empty look on a network with no Mac sends nobody to Settings; one Local Network refused does")
  func localNetworkOnlyWhenRefused() async throws {
    let looks = Recorder<Int>()
    let other = PreferenceStore.inMemory()
    let empty = try await counting(looks)
    let refused = try await controller(defaults: other, browse: .refused)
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
    #expect(emptyPage.macs.isEmpty)
    #expect(refusedPage.localNetwork?.text == MobileWords.localNetworkOff)
  }

  @Test("a visit left a moment ago comes back as the window opens, still kept as left, and one left long ago doesn't")
  func comesBack() async throws {
    let controller = try await controller(paired: [pairedStudio])
    #expect(!controller.comesBack)
    let soon = StageLeft(choiceID: "studio.local", scale: .fit, at: MobileSeams.testDate.addingTimeInterval(-60))
    controller.preferences.left = soon
    #expect(controller.comesBack)
    #expect(controller.preferences.left == soon)
    controller.preferences.left?.at = MobileSeams.testDate.addingTimeInterval(-901)
    #expect(!controller.comesBack)
  }

  @Test("Open Settings opens Echo's page in the system's Settings, in the paste tip and where a visit ended")
  func tipOpensSettings() async throws {
    let opened = Recorder<Int>()
    let controller = try await controller(openSettings: { opened.record(1) })
    controller.send(.keys(.openSystemSettings))
    #expect(opened.all.count == 1)
    controller.send(.main(.viewer(.openSystemSettings)))
    #expect(opened.all.count == 2)
  }

  @Test("a key held in the list of every key is added to the favorites, or taken off them, and kept")
  func favoriteKept() async throws {
    let controller = try await controller()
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
    let controller = try await controller()
    controller.send(.keys(.activate(.customize)))
    #expect(controller.state.settings?.path == MobileSettingsSession.customizeKeys(.row))
    controller.send(.closeSettings)
    controller.send(.customizeKeys)
    #expect(controller.state.settings?.path == MobileSettingsSession.customizeKeys(.row))
  }

  @Test("a change in Customize Keys is kept, and a shortcut made there stands at the middle's end")
  func customizeKeeps() async throws {
    let controller = try await controller()
    controller.send(.customizeKeys)
    controller.send(.keyEditor(.remove(.tab), .row))
    let removed = MobilePreferences(choices, kind: .iPad)
      .keyRow
    #expect(!removed.row.placed.contains(.tab))
    controller.send(.keyEditor(.newShortcut, .row))
    controller.send(.shortcutEditor(.modifier(3, true)))
    controller.send(.shortcutEditor(.key(1)))
    controller.send(.shortcutEditor(.save))
    let kept = MobilePreferences(choices, kind: .iPad).keyRow
    #expect(kept.shortcuts.count == 1)
    #expect(kept.row.middle.last == kept.shortcuts.first.map { KeyRowKey.shortcut($0.id) })
    #expect(controller.state.settings?.path == MobileSettingsSession.customizeKeys(.row))
  }

  @Test("a keyboard plugged in counts as typing on it, so the keys row gives way at once")
  func keyboardPluggedIn() async throws {
    let controller = try await controller()
    let input = try #require(controller.stage?.pane.input)
    controller.keyboard(attached: false)
    #expect(input.lastInput == nil)
    controller.keyboard(attached: true)
    #expect(input.lastInput == .keyOrClick)
  }

  @Test("told a keyboard is attached while one already was, the stage keeps what the person last used")
  func keyboardAttachedAgain() async throws {
    let controller = try await controller()
    let input = try #require(controller.stage?.pane.input)
    controller.keyboard(attached: true)
    #expect(input.lastInput == nil)
  }

  @Test("Show Keys asks for the row with Always while a keyboard is attached, after a touch too, and not without one")
  func showKeysWithAKeyboard() async throws {
    let controller = try await controller()
    let input = try #require(controller.stage?.pane.input)
    input.note(.touch)
    controller.preferences.showKeys = .never
    controller.send(.toggleKeys)
    #expect(controller.preferences.showKeys == .always)
    controller.keyboard(attached: false)
    controller.preferences.showKeys = .never
    controller.send(.toggleKeys)
    #expect(controller.preferences.showKeys == .automatically)
  }

  @Test("with no Mac open Help › Gestures opens on the way chosen for every Mac, not the last Mac's, and ✕ closes it")
  func gestures() async throws {
    let controller = try await controller()
    let input = try #require(controller.stage?.pane.input)
    #expect(controller.state.gestures == nil)
    input.touchMode = .touch
    controller.send(.showGestures)
    #expect(controller.state.gestures == GestureListPresenter.state(KeyboardChoice(), here: .iPad))
    controller.send(.pointing(1))
    #expect(controller.state.gestures?.opensOnTouch == true)
    controller.send(.pointing(2))
    #expect(controller.state.gestures?.opensOnTouch == false)
    controller.send(.closeGestures)
    #expect(controller.state.gestures == nil)
  }

  @Test("Dragging, chosen in Settings, is how Gestures says a drag drops, in Settings and from Help")
  func gesturesDrag() async throws {
    let controller = try await controller()
    controller.send(.openSettings)
    controller.send(.dragging(1))
    #expect(controller.state.settings?.gestures.trackpad.notes.contains(GestureWords.lockedDrag) == true)
    controller.send(.showGestures)
    #expect(controller.state.gestures?.trackpad.notes.contains(GestureWords.lockedDrag) == true)
  }

  @Test("with a Mac open Help › Gestures opens on that Mac's way of pointing")
  func gesturesOfTheOpenMac() async throws {
    let (controller, close) = try await visiting()
    defer { close() }
    let input = try #require(controller.stage?.pane.input)
    controller.send(.pointing(0))
    controller.send(.showGestures)
    input.touchMode = .touch
    #expect(controller.state.gestures?.opensOnTouch == true)
    input.touchMode = .trackpad
    #expect(controller.state.gestures?.opensOnTouch == false)
  }

  @Test("Play the Trackpad Lesson closes Help › Gestures and Settings and puts the lesson back, to play once more")
  func showLessonAgain() async throws {
    let preferences = MobilePreferences(choices, kind: .iPad)
    preferences.trackpadLessonDone = true
    let controller = try await controller()
    for sheet in [MobileEvent.showGestures, .openSettings] {
      controller.send(sheet)
      controller.send(.showLesson)
      #expect(controller.state.gestures == nil)
      #expect(controller.state.settings == nil)
    }
    #expect(!MobilePreferences(choices, kind: .iPad).trackpadLessonDone)
  }

  @Test(
    "Settings and Help › Gestures take each other's place: the window shows one sheet, and a second waits unseen",
    arguments: [MobileEvent.openSettings, .customizeKeys]
  )
  func settingsOrGestures(asked: MobileEvent) async throws {
    let controller = try await controller()
    controller.send(.showGestures)
    controller.send(asked)
    #expect(controller.state.settings != nil)
    #expect(controller.state.gestures == nil)
    controller.send(.showGestures)
    #expect(controller.state.settings == nil)
    #expect(controller.state.gestures != nil)
  }

  @Test(
    "Settings and Gestures take the place of the saving card and of Actions, and wait behind neither",
    arguments: [MobileEvent.openSettings, .showGestures]
  )
  func sheetTakesThePlace(asked: MobileEvent) async throws {
    let script = SignalScript()
    script.say { $0.lowPowerMode = true }
    let (controller, _, close) = try await controlledInput(signals: script.signals)
    defer { close() }
    await untilObserved { controller.state.bar?.saving != nil }
    for over: MobileEvent in [.openSaving, .openPalette] {
      controller.send(over)
      let before = controller.state
      try #require(before.savingCard != nil || before.palette != nil)
      controller.send(asked)
      let after = controller.state
      #expect(after.settings != nil || after.gestures != nil)
      #expect(after.savingCard == nil && after.palette == nil, "\(over) stayed up")
      controller.send(.closeSettings)
      controller.send(.closeGestures)
    }
  }

  @Test("Play the Trackpad Lesson partway through the lesson starts it over at its first step")
  func showLessonStartsOver() async throws {
    let clock = ManualClock()
    let controller = try await controller(clock: clock)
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
    async let pull: Void = controller.pulled()
    await settle()
    #expect(looks.all.count == 1)
    ends.finish()
    await pull
    await eventually { controller.state.home.looking == nil }
    controller.enter(.active)
    await eventually { looks.all.count == 2 }
  }

  @Test("a pull's spinner stays while its look runs, but no longer than a look takes")
  func pullIsBounded() async throws {
    let clock = ManualClock()
    let (browse, ends) = AsyncStream<Void>.makeStream()
    defer { ends.finish() }
    let controller = try await controller(
      nearby: {
        for await _ in browse {}
        return []
      },
      clock: clock
    )
    controller.enter(.active)
    await withTaskCancellationHandler {
      async let pull: Void = controller.pulled()
      await clock.until(asleep: MobileMacs.pullLasts)
      clock.advance(by: MobileMacs.pullLasts)
      await pull
      #expect(controller.search.isLooking)
    } onCancel: {
      // At the test's time limit the look ends too, so a pull that waits for it fails the test and never holds it.
      ends.finish()
    }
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
      ("Add a Device", { $0.send(.main(.select(.add))) }),
      ("an outside request", { $0.take(.add, counting: FirstPicture()) }),
      ("the home’s button", { $0.send(.scan(.open)) }),
      ("other ways", { $0.send(.scan(.otherWays)) }),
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
      #expect(controller.state.scan != nil, "\(way) didn’t open the sheet for adding a Mac")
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
    let controller = try await counting(looks)
    controller.enter(.active)
    await eventually { looks.all.count == 1 && controller.state.home.looking == nil }
    controller.send(.main(.select(.add)))
    controller.enter(.background)
    await settle()
    #expect(looks.all.count == 1)
  }

  // The Macs the page for adding a Mac lists to pair with, by id; none while another page shows.
  private func addPageMacs(_ controller: MobileController) -> [String] {
    controller.state.scan?.page.macs.map(\.id) ?? []
  }

  @Test("no look runs in the background")
  func noLookInBackground() async throws {
    let looks = Recorder<Int>()
    let controller = try await counting(looks)
    controller.enter(.background)
    controller.enter(.inactive)
    await settle()
    #expect(looks.all.isEmpty)
  }

  @Test("no look runs as the scene becomes active while a visit is under way")
  func noLookDuringVisit() async throws {
    let (viewer, host, close) = studioPair()
    defer { close() }
    let looks = Recorder<Int>()
    let controller = try await counting(looks) { _, _, _, _, _ in viewer }
    controller.stage?.visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    try #require(await host.saysHello())
    controller.enter(.inactive)
    controller.enter(.active)
    await settle()
    #expect(looks.all.isEmpty)
  }

  @Test("a look runs as the person leaves a visit")
  func looksAsVisitLeaves() async throws {
    let (viewer, host, close) = studioPair()
    defer { close() }
    let looks = Recorder<Int>()
    let controller = try await counting(looks) { _, _, _, _, _ in viewer }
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
    let controller = try await counting(looks)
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
    let controller = try await counting(looks)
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
    let (viewer, host, close) = studioPair()
    defer { close() }
    var studio = pairedStudio
    studio.routes = [try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 7]))]
    let controller = try await controller(
      paired: [studio],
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

  @Test("a name typed is dialled on this network where a look heard it, and goes once its Mac lets this iPad in")
  func typedGoesOnceLetIn() async throws {
    let (viewer, host, close) = studioPair()
    defer { close() }
    let controller = try await controller(
      paired: [pairedStudio],
      nearby: { [FoundMac(name: "Studio", address: "Studio.local", online: true)] },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.enter(.active)
    await untilObserved { !controller.search.directory.onNetwork.isEmpty }
    controller.send(.typed("Studio"))
    controller.send(.pairTyped)
    #expect(controller.stage?.visit.shown?.address == "Studio.local")
    controller.send(.scan(.otherWays))
    await untilObserved { controller.state.scan?.page.typed == "Studio" }
    try await host.welcome()
    await untilObserved { controller.state.scan?.page.typed == "" }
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

  @Test("a picture gone back from slides away with its keys, which are gone once the page is out of sight")
  func keysSlideAway() async throws {
    let (controller, close) = try await controlling(kind: .iPhone)
    defer { close() }
    controller.send(.pageInSight(true))
    controller.send(.goBack)
    #expect(controller.state.front == .list)
    #expect(controller.state.home.openNow != nil)
    #expect(controller.state.keys != nil)
    controller.send(.pageInSight(false))
    #expect(controller.state.keys == nil)
  }

  @Test("a draw lists the Macs once, with a visit under way and the keys row up")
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

  @Test("until the paired Macs are read, nothing is chosen and no page shows")
  func nothingBeforeMacsRead() async throws {
    let controller = try await controller(paired: [work])
    #expect(controller.state.selected == nil)
    #expect(controller.state.stage == .ground)
    controller.enter(.active)
    await eventually { controller.state.selected == .mac("Work.local") }
  }

  @Test("the row chosen and the column in front are where a controller made again over the same preferences opens")
  func choiceOutlivesController() async throws {
    let first = try await twoPaired()
    first.send(.main(.select(.mac("Studio.local"))))
    let next = try await twoPaired()
    #expect(next.state.selected == .mac("Studio.local"))
    #expect(next.state.front == .page)
  }

  @Test("the choice kept follows the row chosen and the column in front")
  func choiceToKeepFollows() async throws {
    let controller = try await twoPaired()
    controller.send(.main(.select(.mac("Studio.local"))))
    let studio = Chosen.mac(choiceID: ListedMac.choiceID(key: KeyHash.sample("Studio")))
    #expect(MobilePreferences(choices, kind: .iPad).choice == MobileChoice(chosen: studio, front: .page))
    controller.send(.goBack)
    #expect(MobilePreferences(choices, kind: .iPad).choice == MobileChoice(chosen: studio, front: .list))
  }

  @Test("Details of a Mac gone from the list meanwhile opens no page")
  func detailsOfGoneMac() async throws {
    let controller = try await twoPaired()
    controller.send(.main(.select(.mac("Studio.local"))))
    controller.send(.goBack)
    controller.send(.main(.select(.mac("Garage.local"))))
    #expect(controller.state.front == .list)
    #expect(controller.state.selected == .mac("Studio.local"))
  }

  @Test("choosing Add a Device opens its sheet, and what is chosen and in front stays")
  func choosingAddOpensItsSheet() async throws {
    let controller = try await twoPaired()
    let (front, selected) = (controller.state.front, controller.state.selected)
    controller.send(.main(.select(.add)))
    #expect(controller.state.scan?.title == "Add a Device")
    #expect(controller.state.front == front)
    #expect(controller.state.selected == selected)
  }

  @Test("going back from how a visit ended leaves it, so its Mac's page is its own again")
  func backLeavesEnded() async throws {
    let (controller, _, close) = try await pairAgain()
    defer { close() }
    controller.send(.main(.viewer(.codesDiffer)))
    #expect(controller.stage?.visit.shown?.ended == true)
    #expect(controller.state.front == .page)
    controller.send(.pageInSight(true))
    let ending = controller.state.stage
    controller.send(.goBack)
    #expect(controller.stage?.visit.shown == nil)
    #expect(controller.state.front == .list)
    #expect(controller.state.stage == ending)
  }

  @Test(
    "a Mac that didn't answer keeps saying so on the home after going back, and choosing it shows its own page",
    arguments: [LinkError.closed, .tailscaleOff("Studio")]
  )
  func backKeepsUnanswered(why: LinkError) async throws {
    let controller = try await controller(
      paired: [work, pairedStudio],
      ask: { address, _, _ in address == "Studio.local" ? .sharing(KeyHash.sample("Studio")) : .noAnswer },
      dial: { _, _, _, _, _ throws(LinkError) in throw why }
    )
    controller.enter(.active)
    await untilObserved { controller.state.home.everyMac.contains { $0.summary.status == MacWords.ready } }
    controller.send(.main(.open(id: "Studio.local")))
    await untilObserved { controller.stage?.visit.shown?.ended == true }
    controller.send(.goBack)
    let studio = controller.state.home.everyMac.first { $0.summary.name == "Studio" }
    #expect(studio?.summary.status == HomeWords.didntAnswer)
    #expect(controller.state.front == .list)
    controller.send(.main(.select(.mac("Studio.local"))))
    #expect(controller.stage?.visit.shown == nil)
    #expect(controller.state.front == .page)
    guard case .mac(let own) = controller.state.stage else {
      Issue.record("Studio's own page didn't show")
      return
    }
    #expect(own.page.line == MobileWords.cantReachHere)
    #expect(own.page.open == HomeWords.tryAgain)
  }

  @Test("a Mac that didn't answer is ready once a look hears it, not before, and silent after that can't be reached")
  func heardAgain() async throws {
    let answer = Mutex(ProbeAnswer.sharing(KeyHash.sample("Studio")))
    let controller = try await controller(paired: [pairedStudio], ask: { _, _, _ in answer.withLock { $0 } })
    controller.enter(.active)
    await untilObserved { controller.state.home.last?.summary.status == MacWords.ready }
    controller.send(.main(.open(id: "Studio.local")))
    await untilObserved { controller.stage?.visit.shown?.ended == true }
    controller.send(.goBack)
    #expect(controller.state.home.last?.summary.status == HomeWords.didntAnswer)
    answer.withLock { $0 = .noAnswer }
    await controller.pulled()
    #expect(controller.state.home.last?.summary.status == HomeWords.didntAnswer)
    answer.withLock { $0 = .sharing(KeyHash.sample("Studio")) }
    await controller.pulled()
    await untilObserved { controller.state.home.last?.summary.status == MacWords.ready }
    #expect(controller.state.home.last?.trouble == nil)
    answer.withLock { $0 = .noAnswer }
    await controller.pulled()
    #expect(controller.state.home.last?.summary.status == MacWords.cantReach)
  }

  @Test("a Mac let in before that nobody answers at once opened again keeps saying so, not as it stood while it was in")
  func openedAgainUnanswered() async throws {
    let (controller, host, close) = try await letInOnce()
    try await host.control.send(.notice(.ended))
    close()
    await untilObserved { controller.stage?.visit.shown?.ended == true }
    controller.send(.main(.viewer(.again)))
    await untilObserved { controller.stage?.visit.shown?.unanswered == true }
    await controller.pulled()
    #expect(controller.state.stage.note?.title == "Can’t reach Studio")
  }

  @Test("a Mac whose link was lost for good can't be reached as soon as its page is left, not ready")
  func lostIsOutOfReach() async throws {
    let (controller, _, close) = try await letInOnce()
    defer { close() }
    controller.stage?.visit.end(.cantReach(afterDrop: true))
    controller.send(.goBack)
    #expect(controller.state.home.everyMac.map(\.summary.status) == [MacWords.cantReach])
  }

  /// Where a visit stands as it is left.
  enum Leaving: CaseIterable {
    /// Its link went silent, and the picture says so.
    case silent
    /// Its link dropped and is tried again, and the picture says so.
    case triedAgain
    /// Its link dropped just now.
    case dropped
    /// Echo was away.
    case paused
    /// Echo was away, and is back just now.
    case back
  }

  @Test(
    "a Mac whose visit is left once its picture says Reconnecting can't be reached; left sooner, or paused, it's ready",
    arguments: Leaving.allCases
  )
  func leftUnanswered(_ leaving: Leaving) async throws {
    let (controller, _, close) = try await letInOnce()
    defer { close() }
    let visit = try #require(controller.stage?.visit)
    var watching = try #require(visit.state.watched)
    switch leaving {
    case .silent:
      watching.silent = true
      _ = visit.state.heard(.connected(watching))
      visit.state.reconnectingLasted()
    case .triedAgain:
      visit.state.retry(from: watching)
      visit.state.reconnectingLasted()
    case .dropped:
      visit.state.retry(from: watching)
    case .paused:
      visit.pause()
    case .back:
      visit.pause()
      visit.resume()
    }
    controller.send(.main(.viewer(.leave)))
    let expected = leaving == .silent || leaving == .triedAgain ? MacWords.cantReach : MacWords.ready
    #expect(controller.state.home.everyMac.map(\.summary.status) == [expected])
  }

  @Test("a name typed that nobody answered at gives the page to its Mac once a look hears it there")
  func typedHeardAgain() async throws {
    let answer = Mutex(ProbeAnswer.noAnswer)
    let controller = try await controller(
      paired: [work],
      nearby: { [FoundMac(name: "Studio", address: "Studio.local", online: true)] },
      ask: { address, _, _ in address == "Studio.local" ? answer.withLock { $0 } : .noAnswer }
    )
    controller.enter(.active)
    await untilObserved { controller.search.lastLook != nil }
    controller.send(.typed("studio.local"))
    controller.send(.pairTyped)
    await untilObserved { controller.stage?.visit.shown?.ended == true }
    #expect(controller.state.selected == .add)
    answer.withLock { $0 = .sharing(KeyHash.sample("Studio")) }
    await controller.pulled()
    await untilObserved { controller.state.stage.note == nil }
    #expect(controller.state.selected == .mac("Studio.local"))
  }

  @Test("Tailscale turned on after a visit found it off gives the page back to the Mac once a look hears it")
  func tailscaleTurnedOn() async throws {
    let controller = try await controller(
      paired: [pairedStudio],
      ask: { _, _, _ in .sharing(KeyHash.sample("Studio")) },
      dial: { _, _, _, _, _ throws(LinkError) in throw .tailscaleOff("Studio") }
    )
    controller.enter(.active)
    await untilObserved { controller.state.home.last?.summary.status == MacWords.ready }
    controller.send(.main(.open(id: "Studio.local")))
    await untilObserved { controller.state.stage.note?.title == "Can’t reach Studio" }
    controller.enter(.background)
    controller.enter(.active)
    await untilObserved { controller.state.stage.note == nil }
    #expect(controller.state.bar == nil)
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

  @Test("Pair Again… puts away the list of Macs brought back over the picture, so the next picture has the window")
  func pairAgainTakesTheWindow() async throws {
    let controller = try await twoPaired()
    let visit = try #require(controller.stage?.visit)
    visit.shown = .studio(.connected(.studio), choiceID: pairedStudio.choiceID)
    controller.send(.columns(.both))
    #expect(controller.state.columns == .both)
    visit.shown = .studio(.ended(.otherKey), choiceID: pairedStudio.choiceID)
    controller.send(.main(.viewer(.pairAgain)))
    visit.shown = .studio(.connected(.studio), choiceID: pairedStudio.choiceID, serial: 2, opening: 1)
    #expect(controller.state.columns == .page)
  }

  @Test("the columns the system only says back don't draw the window again")
  func columnsSaidBackDrawNothing() async throws {
    let controller = try await twoPaired()
    controller.send(.columns(.page))
    let told = Mutex(0)
    withObservationTracking {
      _ = controller.state
    } onChange: {
      told.withLock { $0 += 1 }
    }
    controller.send(.columns(.page))
    #expect(told.withLock { $0 } == 0)
    controller.send(.columns(.both))
    #expect(told.withLock { $0 } == 1)
  }

  @Test("a change in what the visit shows draws the window once")
  func visitChangeDrawsOnce() async throws {
    let controller = try await twoPaired()
    await untilObserved { !controller.search.isLooking }
    let visit = try #require(controller.stage?.visit)
    visit.shown = .studio(.connected(.studio), choiceID: pairedStudio.choiceID)
    await MainActor.turn()
    let told = Mutex(0)
    func draw() {
      withObservationTracking {
        _ = controller.state
      } onChange: {
        told.withLock { $0 += 1 }
      }
    }
    draw()
    visit.shown?.chrome.note = "Report.pdf was sent"
    draw()
    // What follows the visit takes its turn once the window was drawn for the change.
    await MainActor.turn()
    #expect(told.withLock { $0 } == 1)
  }

  @Test("Try Again's next picture has the window to itself, with the list brought over the last one put away")
  func tryAgainPutsListAway() async throws {
    let (first, host, close) = studioPair()
    let (second, hostAgain, closeAgain) = studioPair()
    defer {
      close()
      closeAgain()
    }
    let links = Mutex([first, second])
    let controller = try await controller(
      paired: [pairedStudio],
      dial: { _, _, _, _, _ throws(LinkError) in
        guard let link = links.withLock({ $0.isEmpty ? nil : $0.removeFirst() }) else {
          throw .closed
        }
        return link
      }
    )
    controller.enter(.active)
    await untilObserved { controller.state.home.everyMac.count == 1 }
    controller.send(.main(.open(id: "Studio.local")))
    try await host.letInWithPicture()
    await untilObserved { controller.state.isOnStage }
    controller.send(.columns(.both))
    try await host.control.send(.notice(.ended))
    await untilObserved { controller.stage?.visit.shown?.ended == true }
    controller.send(.main(.viewer(.again)))
    try await hostAgain.letInWithPicture()
    await untilObserved { controller.state.isOnStage }
    #expect(controller.state.columns == .page)
  }

  @Test("one column wide, nothing goes to the Mac while the home is in front of its visit, and Show gives it back")
  func homeInFrontCoversPicture() async throws {
    let (controller, input, close) = try await controlledInput()
    defer { close() }
    #expect(!input.covered)
    controller.send(.goBack)
    await eventually { input.covered }
    #expect(controller.state.keys == nil)
    controller.send(.showVisit)
    await eventually { !input.covered }
  }

  @Test("Back to the list mutes the Mac's sound")
  func backToListMutes() async throws {
    let (controller, close) = try await hearing()
    defer { close() }
    controller.send(.goBack)
    await untilObserved { controller.stage?.visit.shown?.chrome.sound?.look == .muted }
  }

  @Test("another Mac's page chosen over a visit mutes its Mac's sound")
  func otherPageMutes() async throws {
    let (controller, close) = try await hearing()
    defer { close() }
    controller.send(.main(.select(.mac("Work.local"))))
    await untilObserved { controller.stage?.visit.shown?.chrome.sound?.look == .muted }
  }

  @Test("the scene leaving active mutes the Mac's sound")
  func sceneLeavingMutes() async throws {
    let (controller, close) = try await hearing()
    defer { close() }
    controller.enter(.inactive)
    await untilObserved { controller.stage?.visit.shown?.chrome.sound?.look == .muted }
  }

  @Test("the palette covers a controlled Mac's picture, so nothing typed in it goes there, and once gone gives it back")
  func paletteCoversPicture() async throws {
    let (controller, input, close) = try await controlledInput()
    defer { close() }
    showPalette(controller)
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

  @Test("the palette closed before it ever came on screen gives the picture back at once, and opens again")
  func paletteClosedUnshown() async throws {
    let (controller, input, close) = try await controlledInput()
    defer { close() }
    controller.send(.openPalette)
    controller.send(.palette(.close))
    #expect(input.controlling)
    controller.send(.openPalette)
    #expect(controller.state.palette != nil)
  }

  @Test("⌃⌘K holds the picture's input in the same turn, so a key typed right after it never reaches the Mac")
  func paletteHoldsInputAtOnce() async throws {
    let (controller, input, close) = try await controlledInput()
    defer { close() }
    #expect(!input.began(.test(Self.kUsage, Self.controlFlag | Self.commandFlag, "k")))
    #expect(controller.state.palette != nil)
    #expect(!input.controlling)
    #expect(!input.takesKeys)
    #expect(input.began(.test(Self.aUsage, 0, "a")))
    #expect(input.ended(.test(Self.aUsage, 0, "a")))
  }

  @Test("the keys row's place is laid out by the row's own keys, the person's own and with a hardware keyboard")
  func rowPlace() async throws {
    let (controller, input, close) = try await controlledInput()
    defer { close() }
    controller.preferences.showKeys = .always
    controller.send(.keyEditor(.move(.command, to: .left, before: nil), .row))
    #expect(controller.state.keys?.left.contains(.command) == true)
    #expect(controller.state.picture?.rowCards == controller.state.keys?.cards)
    input.hardwareKeyboard = true
    #expect(controller.state.keys?.right.contains(.keyboard) == false)
    #expect(controller.state.picture?.rowCards == controller.state.keys?.cards)
  }

  @Test("Actions, first on the row's left, opens the palette, its field taking keys, holding input, not the row")
  func actionsKeyOpensPalette() async throws {
    let (controller, input, close) = try await controlledInput()
    defer { close() }
    #expect(controller.state.keys?.left == [.palette, .talk])
    #expect(controller.state.keys?.right.contains(.palette) == false)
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

  @Test("Send Files… in the palette brings up the Files picker only once the palette has gone")
  func paletteRunsAfterLeaving() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    showPalette(controller)
    controller.send(.palette(.run(.sendFiles)))
    #expect(controller.state.palette == nil)
    #expect(controller.picking == nil)
    controller.send(.palette(.dismissed))
    #expect(controller.picking == .files)
    controller.picked(nil)
    #expect(controller.picking == nil)
  }

  @Test("an action run from the palette comes first under Recent the next time it opens, as the device keeps it")
  func paletteRemembersRun() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    showPalette(controller)
    controller.send(.palette(.run(.toggleStats)))
    controller.send(.palette(.dismissed))
    controller.send(.openPalette)
    let recent = controller.state.palette?.sections.first
    #expect(recent?.title == PaletteWords.recent)
    #expect(recent?.rows.map(\.action) == [.toggleStats])
    #expect(MobilePreferences(choices, kind: .iPad).shared.paletteRecents == [.toggleStats])
  }

  @Test("the palette's hold passes to its picker, keeping keys and the Mac's menu off until it goes; files still drop")
  func pickerHoldsInput() async throws {
    let (controller, input, close) = try await controlledInput()
    defer { close() }
    let files = try #require(controller.stage?.visit.files)
    showPalette(controller)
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
    "Show Keyboard run from the palette on a phone brings the keyboard up over the picture once the palette is gone"
  )
  func paletteShowsTheKeyboard() async throws {
    let (controller, input, close) = try await controlledInput(kind: .iPhone)
    defer { close() }
    controller.keyboard(attached: false)
    controller.send(.toggleKeys)
    showPalette(controller)
    #expect(controller.state.palette?.rows.contains { $0.action == .toggleKeyboard && $0.runs } == true)
    controller.send(.palette(.run(.toggleKeyboard)))
    controller.send(.palette(.dismissed))
    #expect(input.typing)
  }

  @Test("Hide Keyboard run from the palette on a phone keeps the on-screen keyboard away as the palette goes")
  func paletteHidesTheKeyboard() async throws {
    let (controller, input, close) = try await controlledInput(kind: .iPhone)
    defer { close() }
    controller.keyboard(attached: false)
    controller.send(.toggleKeys)
    input.toggleKeyboard()
    showPalette(controller)
    let row = controller.state.palette?.rows.first { $0.action == .toggleKeyboard }
    #expect(row?.title == KeyRowKeyWords.hideKeyboard)
    controller.send(.palette(.run(.toggleKeyboard)))
    controller.send(.palette(.dismissed))
    #expect(!input.typing)
  }

  @Test("Give Back Control run as the palette leaves doesn't take control again once control was given back meanwhile")
  func paletteToggleKeepsItsAim() async throws {
    let (controller, input, close) = try await controlledInput()
    defer { close() }
    showPalette(controller)
    controller.send(.palette(.run(.toggleControl)))
    controller.send(.main(.viewer(.watch)))
    controller.send(.palette(.dismissed))
    await settle()
    #expect(!input.controlling)
    #expect(controller.stage?.visit.shown?.chrome.mode != .controlling)
  }

  @Test("a thing the Mac named opens from the palette over the list of Macs too; watched meanwhile, it is said not to")
  func paletteOpensNamed() async throws {
    let (controller, input, close) = try await controlledInput(kind: .iPhone)
    defer { close() }
    let visit = try #require(controller.stage?.visit)
    controller.send(.pageInSight(true))
    controller.send(.goBack)
    controller.send(.pageInSight(false))
    #expect(controller.state.front == .list)
    try openNotes(controller, visit)
    #expect(input.controlling)
    #expect(visit.state.passingNote == nil)
    let mac = try #require(visit.shown?.choiceID)
    #expect(controller.preferences.shared.openedApps == [mac: ["Notes"]])
    showPalette(controller)
    let notes = name(visit)
    #expect(controller.state.palette?.rows.contains { $0.action == notes } == true)
    controller.send(.palette(.query("notes")))
    controller.send(.palette(.run(notes)))
    controller.send(.main(.viewer(.watch)))
    controller.send(.palette(.dismissed))
    #expect(visit.state.passingNote?.hasPrefix("“Notes” didn’t open on Studio") == true)
  }

  // Opens Notes, which the Mac names as the palette opens, by its row.
  private func openNotes(_ controller: MobileController, _ visit: Visit) throws {
    showPalette(controller)
    let notes = name(visit)
    controller.send(.palette(.query("notes")))
    try #require(controller.state.palette?.rows.map(\.action) == [notes])
    controller.send(.palette(.run(notes)))
    controller.send(.palette(.dismissed))
  }

  // The Mac answers the palette with one app, Notes: what runs its row.
  private func name(_ visit: Visit) -> PaletteAction {
    visit.hear(.things(MacThings(ask: visit.named.ask, firstOf: [], apps: ["Notes"])))
    return .mac(MacThing(kind: .app, ask: visit.named.ask, number: 0))
  }

  @Test("a row run as the palette leaves doesn't run once it is gone if it no longer can, as once the Mac locks")
  func paletteRowRevalidates() async throws {
    let (controller, mac, close) = try await watching()
    defer { close() }
    showPalette(controller)
    controller.send(.palette(.run(.sendFiles)))
    try await mac.control.send(.notice(.locked))
    await untilObserved { controller.stage?.visit.paletteStanding == .locked }
    controller.send(.palette(.dismissed))
    #expect(controller.picking == nil)
  }

  @Test("Send Files runs while watching, and files picked to be saved go to a Mac that keeps them, still watched")
  func pickedWhileWatchingSaved() async throws {
    let (controller, mac, close) = try await watching(keeps: true)
    defer { close() }
    var streams = mac.fileStreams()
      .makeAsyncIterator()
    try pickFiles(controller)
    let notes = try Self.notes()
    defer { try? FileManager.default.removeItem(at: notes.deletingLastPathComponent()) }
    controller.picked(.files([notes]))
    let stream = try #require(await streams.next())
    guard case .offer(let offer) = try await stream.next() else {
      Issue.record("nothing was offered")
      return
    }
    #expect(offer.purpose == .kept)
    #expect(controller.stage?.visit.shown?.chrome.chosen == .watching)
    await stream.end()
  }

  @Test("files picked while watching to be placed take control, say why, and are placed")
  func pickedWhileWatchingPlaced() async throws {
    let (controller, _, close) = try await watching(sent: .place)
    defer { close() }
    let asked = Told<Int>()
    try pickFiles(controller)
    #expect(controller.stage?.visit.shown?.chrome.chosen == .watching)
    promiseNotes(controller) { asked.record(1) }
    await asked.until { !asked.all.isEmpty }
    #expect(controller.stage?.visit.shown?.chrome.chosen == .controlling)
    #expect(controller.stage?.visit.shown?.takenFor == .files)
  }

  @Test("a picker opened while watching and cancelled leaves the Mac watched")
  func pickerCancelledWhileWatching() async throws {
    let (controller, _, close) = try await watching()
    defer { close() }
    try pickFiles(controller)
    controller.picked(nil)
    #expect(controller.picking == nil)
    #expect(controller.stage?.visit.shown?.chrome.chosen == .watching)
    #expect(controller.stage?.visit.shown?.takenFor == nil)
  }

  @Test("files picked while watching a Mac that locked meanwhile take no control and go nowhere")
  func pickedWhileWatchingLocked() async throws {
    let (controller, mac, close) = try await watching(sent: .place)
    defer { close() }
    let asked = Recorder<Int>()
    try pickFiles(controller)
    try await mac.control.send(.notice(.locked))
    await untilObserved { controller.stage?.visit.paletteStanding == .locked }
    promiseNotes(controller) { asked.record(1) }
    // Files that go are asked for from the app as they are taken, before it hands them over.
    #expect(controller.stage?.visit.files?.getting == nil)
    #expect(asked.all.isEmpty)
    #expect(controller.stage?.visit.shown?.chrome.mode == .watching)
    #expect(controller.stage?.visit.shown?.takenFor == nil)
  }

  @Test("files to be placed, picked as the person controlled, go nowhere once they chose Watch, which stays")
  func pickedAfterChoosingWatch() async throws {
    let (controller, _, close) = try await watching(sent: .place)
    defer { close() }
    let asked = Recorder<Int>()
    controller.send(.main(.viewer(.control)))
    await untilObserved { controller.stage?.visit.shown?.chrome.mode == .controlling }
    try pickFiles(controller)
    controller.send(.main(.viewer(.watch)))
    promiseNotes(controller) { asked.record(1) }
    // Files that go are asked for from the app as they are taken, before it hands them over.
    #expect(controller.stage?.visit.files?.getting == nil)
    #expect(asked.all.isEmpty)
    #expect(controller.stage?.visit.shown?.chrome.chosen == .watching)
    #expect(controller.stage?.visit.shown?.chrome.transfer != nil)
  }

  @Test("files picked to be saved on a Mac that keeps none go nowhere and leave it watched")
  func savedNeverTakesControl() async throws {
    let (controller, _, close) = try await watching()
    defer { close() }
    try pickFiles(controller)
    let notes = try Self.notes()
    defer { try? FileManager.default.removeItem(at: notes.deletingLastPathComponent()) }
    controller.picked(.files([notes]))
    #expect(controller.stage?.visit.sendRoute == .save)
    #expect(controller.stage?.visit.shown?.chrome.chosen == .watching)
    #expect(controller.stage?.visit.shown?.takenFor == nil)
  }

  @Test("a Show row shows the display it names, asked for by its id")
  func showRowAsksByID() async throws {
    let (controller, close) = try await controlling(twoDisplays: true)
    defer { close() }
    showPalette(controller)
    controller.send(.palette(.run(.showDisplay(2))))
    controller.send(.palette(.dismissed))
    await eventually { controller.stage?.visit.place?.display == 2 }
    #expect(controller.stage?.visit.place?.display == 2)
  }

  @Test("files picked go nowhere once another display was chosen since the picker opened, and the card names them")
  func pickedAfterAnotherDisplay() async throws {
    let (controller, close) = try await controlling(twoDisplays: true)
    defer { close() }
    let asked = Recorder<Int>()
    sendFiles(controller)
    controller.send(.main(.viewer(.showDisplay(2))))
    await eventually { controller.stage?.visit.place?.display == 2 }
    promiseNotes(controller) { asked.record(1) }
    await settle()
    #expect(asked.all.isEmpty)
    #expect(
      controller.stage?.visit.shown?.chrome.transfer?.line
        == "Another display came on screen, so Notes.txt wasn’t sent. Send it again."
    )
  }

  @Test("files picked while watching go nowhere once another display was chosen, and the card names them")
  func pickedWhileWatchingAfterAnotherDisplay() async throws {
    let (controller, close) = try await controlling(twoDisplays: true)
    defer { close() }
    controller.send(.main(.viewer(.watch)))
    try pickFiles(controller)
    controller.send(.main(.viewer(.showDisplay(2))))
    await eventually { controller.stage?.visit.place?.display == 2 }
    promiseNotes(controller) {}
    #expect(
      controller.stage?.visit.shown?.chrome.transfer?.line
        == "Another display came on screen, so Notes.txt wasn’t sent. Send it again."
    )
  }

  @Test("files picked while the link is tried again aren't sent, and the card says the connection dropped")
  func pickedWhileReconnecting() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let visit = try #require(controller.stage?.visit)
    sendFiles(controller)
    visit.state.retry(from: try #require(visit.state.watched))
    visit.redraw()
    let asked = Recorder<Int>()
    promiseNotes(controller) { asked.record(1) }
    #expect(visit.shown?.chrome.transfer?.line == "Notes.txt not sent")
    #expect(visit.shown?.chrome.transfer?.detail == "The connection dropped")
    #expect(asked.all.isEmpty)
  }

  @Test("files picked go nowhere once control was given back and taken again since the picker opened, as the card says")
  func pickedAfterControlRetaken() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let asked = Recorder<Int>()
    sendFiles(controller)
    controller.send(.main(.viewer(.watch)))
    controller.send(.main(.viewer(.control)))
    promiseNotes(controller) { asked.record(1) }
    await settle()
    #expect(asked.all.isEmpty)
    #expect(controller.stage?.visit.shown?.chrome.transfer != nil)
  }

  @Test("files picked and copied while control was given back and taken again never go, and their copies are removed")
  func pickedCopiesDroppedAfterControlRetaken() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let file = try Self.notes()
    let folder = file.deletingLastPathComponent()
    sendFiles(controller)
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

  @Test("a Files picker that failed says on the files card that the files couldn't be read, rather than nothing")
  func failedPickerShowsOnTheCard() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    sendFiles(controller)
    controller.pickFailed()
    await eventually { controller.stage?.visit.shown?.chrome.transfer != nil }
    let card = controller.stage?.visit.shown?.chrome.transfer
    #expect(card?.line == "This iPad couldn’t read the files you picked.")
    #expect(card?.mark == .problem)
  }

  @Test("the end of a transfer is said once, and the next one's again")
  func transferEndSaid() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    let line = "This iPad couldn’t read the files you picked."
    for ends in 1...2 {
      sendFiles(controller)
      controller.pickFailed()
      await said.until { [said] in said.all.count >= ends }
      #expect(said.all == Array(repeating: line, count: ends))
    }
  }

  @Test("the note on the strip of typed text is said once, however the words change under it, and again as it returns")
  func stripNoteSaid() async throws {
    let (controller, input, close) = try await controlledInput()
    defer { close() }
    let waiting = Told<String?>()
    let strip = follow {
      controller.state.strip?.waiting
    } apply: {
      waiting.record($0)
    }
    defer { strip.stop() }
    input.draft("hello")
    input.tapRow(.tab)
    await said.until { [said] in !said.all.isEmpty }
    input.type("x")
    await waiting.until { waiting.last == "hellox" }
    controller.send(.strip(.discard))
    await waiting.until { waiting.last == .some(nil) }
    #expect(said.all == [KeyRowWords.typedMoved("Studio")])
    input.draft("hello")
    input.tapRow(.tab)
    await said.until { [said] in said.all.count > 1 }
  }

  @Test(
    "Send Files… chosen with the list of Macs in front of a controlled visit brings the visit back before its picker"
  )
  func pickingFromTheList() async throws {
    let (controller, close) = try await controlling()
    defer { close() }
    controller.send(.goBack)
    sendFiles(controller)
    #expect(controller.picking == .files)
    #expect(controller.state.front == .page)
  }

  @Test("a key from a keyboard GameController missed shows the palette's keyboard hints, as the stage knows it")
  func paletteHintsFollowAKeyTyped() async throws {
    let controller = try await controller()
    let input = try #require(controller.stage?.pane.input)
    controller.send(.toggleKeys)
    controller.keyboard(attached: false)
    showPalette(controller)
    #expect(controller.state.palette?.hints.isEmpty == true)
    controller.send(.palette(.close))
    controller.send(.palette(.dismissed))
    _ = input.began(.test(Self.aUsage, 0, "a"))
    _ = input.ended(.test(Self.aUsage, 0, "a"))
    controller.send(.openPalette)
    #expect(controller.state.palette?.hints.isEmpty == false)
  }

  @Test("with the list of Macs over a controlled visit the keys stay here, so ⌘K opens Actions")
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
    let controller = try await controller()
    showPalette(controller)
    let chosen = try #require(controller.state.palette?.chosen)
    #expect(chosen == .gestures)
    #expect(controller.state.palette?.lit == chosen)
    controller.send(.palette(.runChosen))
    #expect(controller.state.palette == nil)
    controller.send(.palette(.dismissed))
    #expect(controller.state.gestures != nil)
  }

  @Test("Take Control with the list of Macs over the picture puts the list away, so input goes where the bar says")
  func takeControlUncovers() async throws {
    let (controller, input, close) = try await controlledInput()
    defer { close() }
    controller.send(.oneColumn(false))
    controller.send(.main(.viewer(.watch)))
    await eventually { !input.controlling }
    controller.send(.columns(.both))
    await eventually { input.covered }
    controller.send(.main(.viewer(.control)))
    await eventually { input.controlling }
    #expect(!input.covered)
    #expect(controller.state.columns == .page)
  }

  @Test("Take Control on the pad takes control and tells the pad, where a tap may be its second; no other way tells it")
  func takeControlOnPad() async throws {
    let (controller, input, close) = try await controlledInput()
    defer { close() }
    controller.send(.main(.viewer(.watch)))
    controller.send(.main(.viewer(.control)))
    #expect(input.tookOnPad == nil)
    controller.send(.main(.viewer(.watch)))
    controller.send(.takeOnPad)
    #expect(input.tookOnPad != nil)
    #expect(controller.stage?.visit.shown?.chrome.chosen == .controlling)
  }

  @Test("forgetting another Mac from its page during a visit gives the window back to the visit")
  func forgetAnotherDuringVisit() async throws {
    let (controller, close) = try await visiting(with: [work])
    defer { close() }
    controller.send(.main(.select(.mac("Work.local"))))
    let forget = try #require(controller.state.home.menu.forgets["Work.local"]?.event)
    controller.send(.settings(forget))
    await eventually { controller.state.home.everyMac.isEmpty }
    #expect(controller.state.front == .page)
    #expect(controller.state.bar?.name == "Studio")
  }

  @Test("Disconnect lands on the home one column wide, and leaves the Mac's page beside the list with room for both")
  func disconnectLandsHome() async throws {
    let (viewer, host, close) = studioPair()
    defer { close() }
    let controller = try await studioController(over: viewer)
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
    let (viewer, _, close) = studioPair()
    defer { close() }
    let controller = try await studioController(over: viewer)
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 1 }
    controller.send(.main(.select(.mac("Studio.local"))))
    controller.send(.main(.open(id: "Studio.local")))
    controller.send(.main(.viewer(.leave)))
    #expect(controller.state.front == .page)
    #expect(controller.state.selected == .mac("Studio.local"))
  }

  @Test("Cancel on a pairing begun in the sheet for adding a Mac, opened over a Mac's page, comes back to the home")
  func cancelFromAddLandsHome() async throws {
    let (viewer, _, close) = studioPair()
    defer { close() }
    let controller = try await controller(
      nearby: { [FoundMac(name: "studio", address: "Studio.local", online: true)] },
      ask: { _, _, _ in .sharing(KeyHash.sample("Studio")) },
      dial: { _, _, _, _, _ in viewer }
    )
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 1 }
    controller.send(.main(.select(.mac("Studio.local"))))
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

  @Test("with no paired Macs, once the list is read, the home is in front saying how to add one, a kept choice let go")
  func homeInFrontWithNoMacs() async throws {
    let controller = try await controller(choice: MobileChoice(chosen: .add, front: .list))
    #expect(controller.state.front == .list)
    controller.enter(.active)
    await eventually { controller.state.home.empty != nil }
    #expect(controller.state.front == .list)
    #expect(controller.state.selected == nil)
    #expect(controller.state.stage == .welcome)
  }

  @Test("Change opens Settings on its first page with this device's name being changed, its words still in the field")
  func changeStartsOnTheName() async throws {
    let controller = try await controller()
    controller.send(.deviceName)
    #expect(controller.state.settings?.path == [])
    #expect(controller.state.settings?.device.isEditing == true)
    #expect(controller.state.settings?.device.name == "iPad")
    #expect(controller.state.settings?.closesOnEscape == false)
  }

  @Test("this device's name shows as it is typed where it stands, and is kept as its name when the change ends")
  func deviceNameSaved() async throws {
    let controller = try await controller()
    controller.send(.openSettings)
    controller.send(.deviceName)
    controller.send(.settings(.editor(.name("Maya’s iPad"))))
    #expect(controller.state.settings?.device.name == "Maya’s iPad")
    controller.send(.settings(.editor(.save)))
    #expect(controller.state.settings?.device.isEditing == false)
    #expect(MobilePreferences(choices, kind: .iPad).name == "Maya’s iPad")
    #expect(controller.state.settings?.device.name == "Maya’s iPad")
    controller.send(.deviceName)
    #expect(controller.state.settings?.device.name == "Maya’s iPad")
  }

  @Test("Esc puts this device's name back, and a name cleared or left as iPad is no name of the person's")
  func deviceNameCancelAndClear() async throws {
    let controller = try await controller()
    controller.send(.deviceName)
    controller.send(.settings(.editor(.name("Desk"))))
    controller.send(.settings(.editor(.cancel)))
    #expect(controller.state.settings?.device.name == "iPad")
    #expect(MobilePreferences(choices, kind: .iPad).name == nil)
    controller.send(.deviceName)
    controller.send(.settings(.editor(.name("Desk"))))
    controller.send(.settings(.editor(.save)))
    #expect(MobilePreferences(choices, kind: .iPad).name == "Desk")
    controller.send(.deviceName)
    controller.send(.settings(.editor(.name(""))))
    #expect(controller.state.settings?.device.name.isEmpty == true)
    controller.send(.settings(.editor(.save)))
    #expect(controller.state.settings?.device.name == "iPad")
    #expect(MobilePreferences(choices, kind: .iPad).name == nil)
    controller.send(.deviceName)
    controller.send(.settings(.editor(.save)))
    #expect(MobilePreferences(choices, kind: .iPad).name == nil)
  }

  @Test("closing Settings while this device's name is changed keeps what was typed")
  func deviceNameKeptOnClose() async throws {
    let controller = try await controller()
    controller.send(.deviceName)
    controller.send(.settings(.editor(.name("Desk"))))
    controller.send(.closeSettings)
    #expect(MobilePreferences(choices, kind: .iPad).name == "Desk")
    controller.send(.openSettings)
    #expect(controller.state.settings?.device.isEditing == false)
    #expect(controller.state.settings?.device.name == "Desk")
  }

  @Test("this device's name asked for again while it is changed keeps what was typed in the field")
  func deviceNameAskedTwice() async throws {
    let controller = try await controller()
    controller.send(.deviceName)
    controller.send(.settings(.editor(.name("Desk"))))
    controller.send(.deviceName)
    #expect(controller.state.settings?.device.name == "Desk")
    #expect(controller.state.settings?.device.isEditing == true)
    controller.send(.settings(.editor(.save)))
    #expect(MobilePreferences(choices, kind: .iPad).name == "Desk")
  }

  @Test("a page opening over the first, or Echo going to the background, keeps this device's name as typed")
  func deviceNameKeptOutOfSight() async throws {
    let controller = try await controller()
    controller.send(.deviceName)
    controller.send(.settings(.editor(.name("Desk"))))
    controller.send(.settingsPath([.section(.keyboard)]))
    #expect(MobilePreferences(choices, kind: .iPad).name == "Desk")
    #expect(controller.state.settings?.device.isEditing == false)
    controller.send(.deviceName)
    #expect(controller.state.settings?.path == [])
    controller.send(.settings(.editor(.name("Shelf"))))
    controller.enter(.background)
    #expect(MobilePreferences(choices, kind: .iPad).name == "Shelf")
    #expect(controller.state.settings?.device.isEditing == false)
  }

  @Test("Settings keeps the pages the person opens, and opens on its first page again once closed")
  func settingsPages() async throws {
    let controller = try await controller()
    controller.send(.openSettings)
    #expect(controller.state.settings?.path == [])
    controller.send(.settingsPath([.section(.keyboard)]))
    #expect(controller.state.settings?.path == [.section(.keyboard)])
    controller.send(.closeSettings)
    #expect(controller.state.settings == nil)
    controller.send(.openSettings)
    #expect(controller.state.settings?.path == [])
  }

  @Test("going back from the control shortcut's page to Keyboard lets go of a shortcut being recorded")
  func leavingTheShortcutsPageStopsRecording() async throws {
    let controller = try await controller()
    controller.send(.openSettings)
    controller.send(.settingsPath([.section(.keyboard), .controlShortcut]))
    controller.send(.settings(.recordShortcut))
    #expect(controller.recorder.isRecording)
    controller.send(.settingsPath([.section(.keyboard)]))
    #expect(!controller.recorder.isRecording)
  }

  @Test("Esc is not Settings' to close while the control shortcut is recorded or this device's name is changed")
  func escapeEndsWhatIsUnderWay() async throws {
    let controller = try await twoPaired()
    controller.send(.openSettings)
    #expect(controller.state.settings?.closesOnEscape == true)
    controller.send(.settingsPath([.section(.keyboard), .controlShortcut]))
    controller.send(.settings(.recordShortcut))
    #expect(controller.state.settings?.closesOnEscape == false)
    controller.send(.settings(.recordShortcut))
    #expect(controller.state.settings?.closesOnEscape == true)
    controller.send(.settingsPath([]))
    controller.send(.deviceName)
    #expect(controller.state.settings?.closesOnEscape == false)
    controller.send(.settings(.editor(.cancel)))
    #expect(controller.state.settings?.closesOnEscape == true)
  }

  @Test("Save Energy turned off in Settings is kept, and turned on again")
  func saveEnergyFromSettings() async throws {
    let controller = try await controller()
    controller.send(.openSettings)
    controller.send(.settings(.picture(.saveEnergy(false))))
    #expect(!MobilePreferences(choices, kind: .iPad).saveEnergy)
    #expect(controller.state.settings?.saveEnergy.isOn == false)
    controller.send(.settings(.picture(.saveEnergy(true))))
    #expect(MobilePreferences(choices, kind: .iPad).saveEnergy)
  }

  @Test("Start in Control turned on in Settings is kept, and shows there")
  func startInControlFromSettings() async throws {
    let controller = try await controller()
    controller.send(.openSettings)
    #expect(controller.state.settings?.startInControl.isOn == false)
    controller.send(.settings(.startInControl(true)))
    #expect(MobilePreferences(choices, kind: .iPad).startsInControl)
    #expect(controller.state.settings?.startInControl.isOn == true)
  }

  @Test("Files' choice on Settings' first page is kept, and shows there")
  func sentFilesFromSettings() async throws {
    let controller = try await controller()
    controller.send(.openSettings)
    controller.send(.sentFiles(1))
    #expect(MobilePreferences(choices, kind: .iPad).sentFiles == .save)
    #expect(controller.state.settings?.files.chosen == 1)
  }

  @Test("Save Energy turned off on the saving card is kept, and shows on its switch in Settings")
  func saveEnergyTurnedOff() async throws {
    let controller = try await controller()
    controller.send(.openSettings)
    #expect(controller.state.settings?.saveEnergy.isOn == true)
    controller.send(.saveEnergy(false))
    #expect(!MobilePreferences(choices, kind: .iPad).saveEnergy)
    #expect(controller.state.settings?.saveEnergy.isOn == false)
    // With no visit there is no mark, so its card never shows.
    controller.send(.openSaving)
    #expect(controller.state.savingCard == nil)
  }

  @Test("while the saving card is open nothing goes to the Mac, the stage takes no key, and the keys row stays, dimmed")
  func savingCardCoversStage() async throws {
    let script = SignalScript()
    script.say { $0.lowPowerMode = true }
    let (controller, input, close) = try await controlledInput(signals: script.signals)
    defer { close() }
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

  @Test("as the mark goes, its card shuts and control comes back, and the card stays shut as the mark comes again")
  func savingCardShutsWithMark() async throws {
    let script = SignalScript()
    script.say { $0.lowPowerMode = true }
    let (controller, input, close) = try await controlledInput(signals: script.signals)
    defer { close() }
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

  @Test("asked for while there is no mark, the saving card stays shut and control never stops")
  func savingCardNeedsMark() async throws {
    let (controller, input, close) = try await controlledInput()
    defer { close() }
    let stops = Recorder<Bool>()
    input.follow(for: stops, StageFollower(controlChanged: { stops.record($0) }))
    controller.send(.openSaving)
    await settle()
    #expect(controller.state.savingCard == nil)
    #expect(stops.all.isEmpty)
  }

  @Test("with Never the keys row hides while controlling, and words waiting still show with Send")
  func showKeysNever() async throws {
    let (controller, input, close) = try await controlledInput()
    defer { close() }
    #expect(controller.state.keys != nil)
    controller.send(.showKeys(2))
    #expect(controller.state.keys == nil)
    input.draft("hello")
    #expect(controller.state.keys == nil)
    #expect(controller.state.strip?.waiting == "hello")
  }

  @Test("in the background the typing row hides what waits, keeping its room, and shows it again on the way back")
  func backgroundVeilsTyping() async throws {
    let (controller, input, close) = try await controlledInput()
    defer { close() }
    input.draft("hello")
    controller.enter(.background)
    #expect(controller.state.strip?.veiled == true)
    #expect(controller.state.strip?.waiting == "hello")
    controller.enter(.inactive)
    #expect(controller.state.strip?.veiled == false)
  }

  @Test(
    "a press on the picture puts away the list of Macs over it, and leaves Settings open where it covers the picture"
  )
  func pressUncoversOnlyTheList() async throws {
    let (controller, input, close) = try await controlledInput()
    defer { close() }
    controller.send(.oneColumn(false))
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
    let controller = try await controller()
    controller.send(.openSettings)
    controller.send(.pointing(2))
    #expect(MobilePreferences(choices, kind: .iPad).pointingDefault == nil)
    let touch = controller.state.settings?.sections
      .first { $0.section == .touch }
    #expect(touch?.value == "Automatically")
  }

  @Test(
    "Pointing chosen in Settings with a Mac open is how fingers point as Settings closes, sideways and upright",
    arguments: [CGSize(width: 1366, height: 954), CGSize(width: 1024, height: 1296)]
  )
  func pointingChosenWhileOpen(_ window: CGSize) async throws {
    let (controller, input, close) = try await controlledInput()
    defer { close() }
    controller.send(.pictureRoom(PictureRoom(whole: window)))
    #expect(input.touchMode == .trackpad)
    let uncovered = Recorder<TouchMode>()
    input.follow(
      for: uncovered,
      StageFollower(controlChanged: { controls in
        if controls {
          uncovered.record(input.touchMode)
        }
      })
    )
    for place in [1, 0] {
      controller.send(.openSettings)
      await untilObserved { !input.controlling }
      controller.send(.pointing(place))
      controller.send(.closeSettings)
      await untilObserved { input.controlling }
    }
    #expect(uncovered.all == [.touch, .trackpad])
  }

  @Test("Pointing chosen for the open Mac alone is how fingers point as its picture comes back")
  func macPointingWhileOpen() async throws {
    let (controller, input, close) = try await controlledInput()
    defer { close() }
    controller.send(.pictureRoom(PictureRoom(whole: CGSize(width: 1366, height: 954))))
    let studio = try #require(controller.stage?.visit.shown?.choiceID)
    controller.send(.goBack)
    await untilObserved { !input.controlling }
    controller.send(.macPointing(studio, 2))
    controller.send(.showVisit)
    await untilObserved { input.controlling }
    #expect(input.touchMode == .touch)
  }

  @Test("Pointing on a Mac's page sets the way for that Mac alone, and Default gives it back to Settings › Touch")
  func macPointing() async throws {
    let controller = try await twoPaired()
    controller.send(.main(.select(.mac("Studio.local"))))
    let studio = try #require(pageFacts(controller)?.id)
    controller.send(.macPointing(studio, 2))
    #expect(pageFacts(controller)?.pointing.chosen == 2)
    let picked = MobilePreferences(choices, kind: .iPad)
    #expect(picked.pointing == [studio: .touch])
    #expect(picked.pointingDefault == .trackpad)
    controller.send(.main(.select(.mac("Work.local"))))
    #expect(pageFacts(controller)?.pointing.chosen == 0)
    controller.send(.macPointing(studio, 0))
    controller.send(.main(.select(.mac("Studio.local"))))
    #expect(pageFacts(controller)?.pointing.chosen == 0)
    let kept = MobilePreferences(choices, kind: .iPad)
    #expect(kept.pointing.isEmpty)
  }

  @Test("Cancel in a Mac's editor puts its name and icon back")
  func renameAndCancel() async throws {
    let controller = try await twoPaired()
    controller.send(.main(.edit(.mac("Studio.local"), .onRow)))
    controller.send(.settings(.editor(.name("Desk"))))
    controller.send(.settings(.editor(.icon(.iMac))))
    #expect(controller.state.home.everyMac.map(\.summary.name) == ["Work", "Desk"])
    controller.send(.settings(.editor(.cancel)))
    #expect(controller.state.home.everyMac.map(\.summary.name) == ["Work", "Studio"])
    #expect(controller.state.home.editor == nil)
    let kept = MobilePreferences(choices, kind: .iPad)
    #expect(kept.macLooks.look(ListedMac.choiceID(key: KeyHash.sample("Studio"))) == MacLook())
  }

  @Test("Rename… in a paired Mac's row's menu opens the editor beside the row, and Save keeps the name")
  func renameFromRow() async throws {
    let controller = try await twoPaired()
    controller.send(.main(.edit(.mac("Studio.local"), .onRow)))
    #expect(controller.state.home.editor?.shows(.mac("Studio.local"), at: .onRow) == true)
    #expect(controller.state.settings == nil)
    controller.send(.settings(.editor(.name("Desk"))))
    #expect(controller.state.home.everyMac.map(\.summary.name) == ["Work", "Desk"])
    controller.send(.settings(.editor(.save)))
    #expect(controller.state.home.editor == nil)
    let kept = MobilePreferences(choices, kind: .iPad)
    #expect(kept.macLooks.look(ListedMac.choiceID(key: KeyHash.sample("Studio"))) == MacLook(name: "Desk"))
  }

  @Test("Rename on a paired Mac's page opens the editor there, every place shows the draft, and Save keeps it")
  func renameFromPage() async throws {
    let controller = try await twoPaired()
    controller.send(.main(.select(.mac("Studio.local"))))
    controller.send(.main(.edit(.mac("Studio.local"), .onPage)))
    let editor = pageEditor(controller)
    #expect(editor?.shows(.mac("Studio.local"), at: .onPage) == true)
    controller.send(.main(.editor(.name("Desk"))))
    controller.send(.main(.editor(.icon(.iMac))))
    #expect(controller.state.home.everyMac.map(\.summary.name) == ["Work", "Desk"])
    #expect(controller.state.home.everyMac.last?.summary.symbol == MacIcon.iMac.symbol)
    controller.send(.main(.editor(.save)))
    #expect(pageEditor(controller) == nil)
    let kept = MobilePreferences(choices, kind: .iPad)
    let look = kept.macLooks.look(ListedMac.choiceID(key: KeyHash.sample("Studio")))
    #expect(look == MacLook(name: "Desk", icon: .iMac))
  }

  @Test("Forget in a row's menu forgets the Mac, and one that fails shows the Mac's page, which says why")
  func forgetFromRow() async throws {
    let (keeping, refuse, _) = Self.refusingKeeping()
    let den = PairedMac(name: "Den", address: "Den.local", key: KeyHash.sample("Den"), mayConnectHere: false)
    let controller = try await controller(paired: [work, pairedStudio, den], keeping: keeping)
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 3 }
    let menu = controller.state.home.menu
    let forgetDen = try #require(menu.forgets["Den.local"]?.event)
    controller.send(.settings(forgetDen))
    await eventually { controller.state.home.everyMac.map(\.summary.name) == ["Work", "Studio"] }
    #expect(controller.state.settings == nil)
    controller.send(.main(.select(.mac("Work.local"))))
    controller.send(.goBack)
    refuse()
    let studio = try #require(menu.forgets["Studio.local"]?.event)
    controller.send(.settings(studio))
    await eventually { links(controller)?.failure != nil }
    #expect(links(controller)?.failure == LinkError.pairedMacsUnsaved.description)
    #expect(controller.state.selected == .mac("Studio.local"))
    #expect(controller.state.front == .page)
    #expect(controller.state.settings == nil)
    #expect(controller.state.home.everyMac.map(\.summary.name) == ["Work", "Studio"])
  }

  @Test("opening Settings keeps the name being changed in a Mac's editor, as it shows")
  func openingSettingsKeepsDraft() async throws {
    let controller = try await twoPaired()
    controller.send(.main(.edit(.mac("Studio.local"), .onRow)))
    controller.send(.settings(.editor(.name("Desk"))))
    controller.send(.openSettings)
    #expect(controller.state.home.editor == nil)
    let kept = MobilePreferences(choices, kind: .iPad)
    #expect(kept.macLooks.look(ListedMac.choiceID(key: KeyHash.sample("Studio"))) == MacLook(name: "Desk"))
    #expect(controller.state.home.everyMac.map(\.summary.name) == ["Work", "Desk"])
  }

  @Test("starting to change a second Mac keeps the first one's name as it shows")
  func secondEditKeepsFirst() async throws {
    let controller = try await twoPaired()
    controller.send(.main(.edit(.mac("Studio.local"), .onRow)))
    controller.send(.settings(.editor(.name("Desk"))))
    controller.send(.main(.edit(.mac("Work.local"), .onRow)))
    let kept = MobilePreferences(choices, kind: .iPad)
    #expect(kept.macLooks.look(ListedMac.choiceID(key: KeyHash.sample("Studio"))) == MacLook(name: "Desk"))
    #expect(controller.state.home.editor?.shows(.mac("Work.local"), at: .onRow) == true)
  }

  @Test("a Forget that fails says why on the Mac's page until another page is chosen, and the Mac stays")
  func failedForgetShowsWhy() async throws {
    let (keeping, refuse, _) = Self.refusingKeeping()
    let controller = try await twoPaired(keeping: keeping)
    controller.send(.main(.select(.mac("Studio.local"))))
    let studio = try #require(links(controller)?.forget.event)
    refuse()
    controller.send(.settings(studio))
    await eventually { links(controller)?.failure != nil }
    #expect(links(controller)?.failure == LinkError.pairedMacsUnsaved.description)
    #expect(controller.state.home.everyMac.map(\.summary.name) == ["Work", "Studio"])
    controller.send(.main(.select(.mac("Studio.local"))))
    #expect(links(controller)?.failure != nil)
    controller.send(.main(.select(.mac("Work.local"))))
    #expect(links(controller)?.failure == nil)
    controller.send(.main(.select(.mac("Studio.local"))))
    #expect(links(controller)?.failure == nil)
  }

  @Test("Forget asked again, or the Mac opened, takes away why the last Forget failed")
  func failedForgetCleared() async throws {
    let (keeping, refuse, refused) = Self.refusingKeeping()
    let controller = try await twoPaired(keeping: keeping)
    controller.send(.main(.select(.mac("Studio.local"))))
    let studio = try #require(links(controller)?.forget.event)
    refuse()
    controller.send(.settings(studio))
    await eventually { links(controller)?.failure != nil }
    controller.send(.settings(studio))
    #expect(links(controller)?.failure == nil)
    await eventually { refused() == 2 && links(controller)?.failure != nil }
    controller.send(.main(.open(id: "Studio.local")))
    controller.send(.main(.viewer(.leave)))
    await eventually { links(controller) != nil }
    #expect(links(controller)?.failure == nil)
  }

  @Test("a Forget that fails during a visit leaves the visit as it is, and the Mac's page says why once it is chosen")
  func failedForgetDuringVisit() async throws {
    let (keeping, refuse, refused) = Self.refusingKeeping()
    let (controller, close) = try await visiting(with: [work], keeping: keeping)
    defer { close() }
    let stage = controller.state.stage
    let front = controller.state.front
    refuse()
    controller.send(.settings(.forgetOpened(ListedMac.choiceID(key: KeyHash.sample("Work")))))
    await eventually { refused() == 1 }
    await settle()
    #expect(controller.state.stage == stage)
    #expect(controller.state.front == front)
    #expect(controller.state.selected == .mac("Studio.local"))
    controller.send(.main(.select(.mac("Work.local"))))
    #expect(links(controller)?.failure == LinkError.pairedMacsUnsaved.description)
  }

  @Test("Forget on a Mac's page asks as its row does, and gives the window back to the home")
  func forgetFromPage() async throws {
    let controller = try await twoPaired()
    controller.send(.main(.select(.mac("Studio.local"))))
    guard case .mac(let shown) = controller.state.stage, let links = shown.links else {
      Issue.record("Studio's links didn't show")
      return
    }
    let onRow = try #require(controller.state.home.menu.forgets["Studio.local"])
    #expect(links.forget.question == onRow.question)
    #expect(links.forget.event == onRow.event)
    #expect(controller.state.front == .page)
    controller.send(.settings(links.forget.event))
    await eventually { controller.state.home.everyMac.map(\.summary.name) == ["Work"] }
    #expect(controller.state.front == .list)
  }

  @Test("forgetting a Mac forgets the name chosen for it")
  func forgetForgetsLook() async throws {
    let studio = ListedMac.choiceID(key: KeyHash.sample("Studio"))
    let controller = try await twoPaired()
    controller.send(.main(.edit(.mac("Studio.local"), .onRow)))
    controller.send(.settings(.editor(.name("Desk"))))
    controller.send(.settings(.editor(.save)))
    let named = MobilePreferences(choices, kind: .iPad)
    #expect(named.macLooks.look(studio) == MacLook(name: "Desk"))
    controller.send(.settings(.forgetOpened(studio)))
    await eventually { controller.state.home.everyMac.count == 1 }
    let kept = MobilePreferences(choices, kind: .iPad)
    #expect(kept.macLooks.look(studio) == MacLook())
  }

  @Test("forgetting a Mac forgets the way fingers point on it, and leaves another Mac's")
  func forgetForgetsPointing() async throws {
    let studio = ListedMac.choiceID(key: KeyHash.sample("Studio"))
    let work = ListedMac.choiceID(key: KeyHash.sample("Work"))
    let picked = MobilePreferences(choices, kind: .iPad)
    picked.pointing = [studio: .trackpad, "Studio.local": .trackpad, work: .touch]
    let controller = try await twoPaired()
    controller.send(.settings(.forgetOpened(studio)))
    await eventually { controller.state.home.everyMac.count == 1 }
    let kept = MobilePreferences(choices, kind: .iPad)
    #expect(kept.pointing == [work: .touch])
  }

  @Test("Forget clears a Mac's kept zooms, and leaves another Mac's")
  func forgetForgetsZooms() async throws {
    let studio = ListedMac.choiceID(key: KeyHash.sample("Studio"))
    let work = ListedMac.choiceID(key: KeyHash.sample("Work"))
    let kept = KeptZoom(zoom: 1, middle: CGPoint(x: 0.5, y: 0.5))
    let picked = MobilePreferences(choices, kind: .iPad)
    picked.zooms = [studio: ["1": kept], "Studio.local": ["1": kept], work: ["1": kept]]
    let controller = try await twoPaired()
    controller.send(.settings(.forgetOpened(studio)))
    await eventually { controller.state.home.everyMac.count == 1 }
    #expect(MobilePreferences(choices, kind: .iPad).zooms == [work: ["1": kept]])
  }

  @Test("forgetting the Mac being visited, zoomed in and typing in Line, keeps neither its zoom nor its Line")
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
      return Array(controller.state.home.menu.forgets.keys) == ["Studio.local"]
    }
    #expect(controller.stage?.visit.shown != nil)
    controller.send(.settings(.forgetOpened(ListedMac.choiceID(key: KeyHash.sample("Studio")))))
    await eventually { controller.stage?.visit.shown == nil }
    #expect(controller.state.bar == nil)
  }

  @Test(
    "Add a Device chosen from the list during a visit opens its sheet over it, and the Mac's row brings the visit back"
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

  @Test("another Mac chosen during a visit shows its page, the visit going on, and only its Open lets the visit go")
  func anotherMacDuringVisit() async throws {
    let (viewer, host, close) = studioPair()
    defer { close() }
    let controller = try await controller(
      paired: [work, pairedStudio],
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

  @Test("the still is wanted only while the view says the card is in sight")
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

  @Test("no still is made under Settings or in a scene that isn't active, and one is again once they are over")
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

  @Test("while the device saves the card's stills come at the slower beat")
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

  @Test("with no visit open no still is wanted, whatever the view says")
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
  private func visiting(
    with others: [PairedMac] = [],
    keeping: ListKeeping = .unsaved()
  ) async throws -> (MobileController, @Sendable () -> Void) {
    let (viewer, host, close) = studioPair()
    let controller = try await controller(
      paired: others + [pairedStudio],
      keeping: keeping,
      dial: { address, _, _, _, _ throws(LinkError) in
        guard address == "Studio.local" else {
          throw .closed
        }
        return viewer
      }
    )
    controller.enter(.active)
    await untilObserved { controller.state.home.everyMac.count == others.count + 1 }
    controller.send(.main(.open(id: "Studio.local")))
    try await host.letIn()
    try await host.control.send(.notice(.screenRecordingOff))
    await untilObserved { controller.stage?.visit.shown?.chrome.message?.isBusy == false }
    return (controller, close)
  }

  private func controlledInput(
    signals: DeviceSignals = .cool,
    kind: DeviceKind = .iPad
  ) async throws -> (MobileController, StageInput, @Sendable () -> Void) {
    let (controller, close) = try await controlling(signals: signals, kind: kind)
    do {
      return (controller, try #require(controller.stage?.pane.input), close)
    } catch {
      close()
      throw error
    }
  }

  // Studio is paired and visited, its picture drawn, in a key window; the person controls it and asked for the keys
  // row, with sent files placed. The device says what `signals` do.
  // With two displays, Studio shows the first and answers each viewport told.
  private func controlling(
    signals: DeviceSignals = .cool,
    kind: DeviceKind = .iPad,
    twoDisplays: Bool = false
  ) async throws -> (MobileController, @Sendable () -> Void) {
    let (viewer, host, close) = studioPair()
    let controller = try await studioController(over: viewer, signals: signals, kind: kind)
    controller.preferences.sentFiles = .place
    controller.enter(.active)
    await untilObserved { controller.state.home.everyMac.count == 1 }
    controller.send(.main(.open(id: "Studio.local")))
    if twoDisplays {
      let displays = [1, 2].map { id in
        DisplayInfo.retina(id: id, name: "", width: 32, height: 32)
      }
      try await StartingMac(host)
        .letIn(showing: displays)
      await untilObserved { controller.stage?.pane.shape != nil }
      controller.stage?.pane.resize(CGSize(width: 64, height: 64), window: CGSize(width: 32, height: 32))
      await eventually { controller.stage?.visit.place != nil }
    } else {
      try await host.showPicture()
      await untilObserved { controller.state.isOnStage }
    }
    let input = try #require(controller.stage?.pane.input)
    input.keyChanged(true, for: input)
    controller.send(.toggleKeys)
    controller.send(.toggleControl)
    await untilObserved { input.controlling }
    return (controller, close)
  }

  // Studio is paired and let this iPad in, so its row counts it as there; dialled again, nobody answers.
  private func letInOnce() async throws -> (MobileController, EchoLink.Link, @Sendable () -> Void) {
    let (viewer, host, close) = studioPair()
    let dials = Recorder<String>()
    let controller = try await controller(
      paired: [pairedStudio],
      dial: { address, _, _, _, _ throws(LinkError) in
        dials.record(address)
        guard dials.all.count == 1 else {
          throw .closed
        }
        return viewer
      }
    )
    controller.enter(.active)
    await untilObserved { controller.state.home.everyMac.count == 1 && !controller.search.isLooking }
    controller.send(.main(.open(id: "Studio.local")))
    try await host.welcome()
    await untilObserved { controller.search.directory.isHeard(at: "Studio.local") }
    return (controller, host, close)
  }

  // Studio is paired, after `others`, and visited, its picture drawn, in a key window; the person watches it and asked
  // for the keys row, with sent files going as `sent`. Studio says it keeps files sent so when `keeps`, and otherwise
  // answers nothing of it.
  private func watching(
    beside others: [PairedMac] = [],
    keeps: Bool = false,
    sent: SentFiles = .save
  ) async throws -> (MobileController, EchoLink.Link, @Sendable () -> Void) {
    let (viewer, host, close) = studioPair()
    let controller = try await studioController(over: viewer, beside: others)
    controller.preferences.sentFiles = sent
    controller.enter(.active)
    await untilObserved { controller.state.home.everyMac.count == others.count + 1 }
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

  // Studio is watched as above, with Work listed beside it, and its sound asked for by a press of its speaker.
  private func hearing() async throws -> (MobileController, @Sendable () -> Void) {
    let (controller, _, close) = try await watching(beside: [work], keeps: true)
    controller.send(.main(.viewer(.wantSound(true))))
    await untilObserved { controller.stage?.visit.shown?.chrome.sound?.look == .starting }
    return (controller, close)
  }

  private func showPalette(_ controller: MobileController) {
    controller.send(.openPalette)
    controller.send(.palette(.appeared))
  }

  private func sendFiles(_ controller: MobileController) {
    showPalette(controller)
    controller.send(.palette(.run(.sendFiles)))
    controller.send(.palette(.dismissed))
  }

  private func promiseNotes(_ controller: MobileController, asked: @escaping @Sendable () -> Void) {
    controller.picked(
      .promised(name: "Notes.txt", count: 1) {
        asked()
        return nil
      }
    )
  }

  // Send Files run from the palette over the visit, its picker up.
  private func pickFiles(_ controller: MobileController) throws {
    sendFiles(controller)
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

  // The rows that rename and forget the Mac whose page shows, with why its last Forget failed.
  private func links(_ controller: MobileController) -> MacLinksState? {
    guard case .mac(let shown) = controller.state.stage else {
      return nil
    }
    return shown.links
  }

  // The facts on the page of the Mac that shows, with which of Pointing's choices is chosen.
  private func pageFacts(_ controller: MobileController) -> MacFactsState? {
    guard case .mac(let shown) = controller.state.stage else {
      return nil
    }
    return shown.facts
  }

  // The editor on the page shown beside the Macs, if any.
  private func pageEditor(_ controller: MobileController) -> MacEditorState? {
    guard case .mac(let shown) = controller.state.stage else {
      return nil
    }
    return shown.page.editor
  }

  // Work and Studio are paired and listed, in that order, with neither chosen yet.
  private func twoPaired(keeping: ListKeeping = .unsaved()) async throws -> MobileController {
    let controller = try await controller(paired: [work, pairedStudio], keeping: keeping)
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 2 }
    return controller
  }

  // A place for the paired Macs that keeps nothing new once told to refuse, as when the Keychain does.
  // `refused` says how many times it has.
  private static func refusingKeeping() -> (
    keeping: ListKeeping, refuse: @Sendable () -> Void, refused: @Sendable () -> Int
  ) {
    let kept = ListKeeping.unsaved()
    // Whether it refuses, and how many times it has.
    let refuses = Mutex((false, 0))
    let keeping = ListKeeping(read: kept.read) { data throws(LinkError) in
      let refused = refuses.withLock { state in
        state.1 += state.0 ? 1 : 0
        return state.0
      }
      guard !refused else {
        throw .pairedMacsUnsaved
      }
      try kept.write(data)
    }
    return (keeping, { refuses.withLock { $0.0 = true } }, { refuses.withLock { $0.1 } })
  }

  // Work is paired and listed first. Studio, found sharing under its host's name, is paired from its row and has let
  // this iPad in; it is open here and has a paired Mac's menu once the paired list was read again.
  private func pairFound() async throws -> (MobileController, EchoLink.Link, @Sendable () -> Void) {
    let (viewer, host, close) = studioPair()
    let controller = try await controller(
      paired: [work],
      nearby: { [FoundMac(name: "studio", address: "Studio.local", online: true)] },
      ask: { address, _, _ in address == "Studio.local" ? .sharing(KeyHash.sample("Studio")) : .noAnswer },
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
    await eventually { controller.state.home.menu.forgets["Studio.local"] != nil }
    return (controller, host, close)
  }

  // Work is paired and listed first. Studio, paired too, answers with another key, as after Echo was installed there
  // again. Opened from its row, it was paired again: its old key is forgotten, so its row reads the name it was found
  // under, and its visit waits for the person to compare the code.
  private func pairAgain() async throws -> (MobileController, EchoLink.Link, @Sendable () -> Void) {
    let newKey = KeyHash.sample("Studio again")
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: newKey)
    let controller = try await controller(
      paired: [work, pairedStudio],
      nearby: { [FoundMac(name: "studio", address: "Studio.local", online: true)] },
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
    await eventually { controller.state.home.everyMac.map(\.summary.name) == ["Work", "studio"] }
    try await host.pairByHand()
    await eventually { controller.stage?.visit.shown?.chrome.message?.action?.event == .codesMatch }
    return (controller, host, close)
  }
}
