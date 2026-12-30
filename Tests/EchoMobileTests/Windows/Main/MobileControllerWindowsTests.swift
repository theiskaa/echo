import CoreGraphics
import EchoFront
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoMobile

/// The card of the Mac's windows over a whole window, controlling Studio.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct MobileControllerWindowsTests {
  private let clock = ManualClock()
  private static let windows = [
    MacWindow.sample(id: 7, app: "Numbers", title: "Budget"),
    MacWindow.sample(id: 9, app: "Mail", title: "Inbox"),
  ]

  // Studio paired, visited and controlled, its picture drawn.
  private func controlling() async throws -> (MobileController, StageController, NamingMac, @Sendable () -> Void) {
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

  @Test("the button stands watching and controlling alike, and while watching takes control, then opens the card")
  func fromWatching() async throws {
    let (controller, stage, _, close) = try await controlling()
    defer { close() }
    let button = try #require(controller.windowsButton)
    controller.send(.toggleControl)
    await untilObserved { !stage.pane.input.controlling }
    #expect(controller.windowsButton == button && button.isEnabled)
    controller.send(.keys(.windows(.toggle)))
    await untilObserved { controller.showsWindows }
    #expect(stage.pane.input.controlling)
    controller.send(.toggleControl)
    await untilObserved { !stage.pane.input.controlling }
    controller.send(.toggleControl)
    await untilObserved { stage.pane.input.controlling }
    #expect(!controller.showsWindows)
  }

  @Test("the card opens on the windows the Mac named and has it name them anew")
  func opens() async throws {
    let (controller, _, mac, close) = try await controlling()
    defer { close() }
    #expect(try await !mac.name(Self.windows).commands)
    await untilObserved { controller.stage?.visit.named.windows.isEmpty == false }
    controller.preferences.showKeys = .never
    #expect(controller.state.keys == nil)
    controller.send(.keys(.windows(.toggle)))
    let card = try #require(controller.state.keys?.windows)
    #expect(card.windows.map(\.title) == ["Budget", "Inbox"])
    #expect(card.windows.map(\.isFront) == [true, false])
    #expect(controller.windowsButton?.isOpen == true)
    _ = try await mac.name([])
    await untilObserved { controller.state.keys?.windows?.empty?.words == "Studio has no windows open." }
    controller.send(.keys(.windows(.close)))
    #expect(controller.state.keys == nil)
  }

  @Test("a picture is asked for as its window comes into sight, the next once it came, none while the card is closed")
  func pictures() async throws {
    let (controller, stage, mac, close) = try await controlling()
    defer { close() }
    _ = try await mac.name(Self.windows)
    await untilObserved { controller.stage?.visit.named.namesWindows == true }
    controller.send(.keys(.windows(.sees(9, CGSize(width: 300, height: 162), tile: UUID()))))
    controller.send(.keys(.windows(.toggle)))
    let newest = try await mac.name(Self.windows).ask
    await untilObserved { stage.visit.named.answered == newest }
    controller.send(.keys(.windows(.sees(7, CGSize(width: 300, height: 162), tile: UUID()))))
    let first = try await mac.pictureWanted()
    #expect(first.ask == newest)
    try await mac.answer(first)
    let second = try await mac.pictureWanted()
    #expect(Set([first.window, second.window]) == [7, 9])
  }

  @Test("the last pictures stay through the command palette, until the Mac names its windows without them")
  func keepsPictures() async throws {
    let (controller, stage, mac, close) = try await controlling()
    defer { close() }
    _ = try await mac.name(Self.windows)
    await untilObserved { controller.stage?.visit.named.namesWindows == true }
    stage.windows.came(.pixel(), of: 7, ask: stage.visit.named.ask)
    controller.send(.openPalette)
    _ = try await mac.name(Self.windows)
    controller.send(.palette(.close))
    #expect(stage.windows.pictures.images[7] != nil)
    controller.send(.keys(.windows(.toggle)))
    _ = try await mac.name([])
    await untilObserved { stage.windows.pictures.images.isEmpty }
  }

  @Test("the card takes the room of Echo's keyboard, and a display chosen on it closes it")
  func room() async throws {
    let (controller, stage, mac, close) = try await controlling()
    defer { close() }
    _ = try await mac.name(Self.windows)
    await untilObserved { controller.stage?.visit.named.namesWindows == true }
    stage.pane.input.toggleKeyboard()
    #expect(stage.pane.input.typing)
    controller.send(.keys(.windows(.toggle)))
    #expect(!stage.pane.input.typing && controller.showsWindows)
    controller.send(.keys(.windows(.display(1))))
    #expect(!controller.showsWindows)
  }

  @Test("in full screen the card stands at the side of the keys, which a touch on the Mac puts away once it closed")
  func fullScreen() async throws {
    let (controller, stage, mac, close) = try await controlling()
    defer { close() }
    _ = try await mac.name(Self.windows)
    await untilObserved { controller.windowsButton != nil }
    controller.preferences.fullScreen.taught = true
    controller.send(.main(.toggleFullScreen))
    #expect(controller.state.fullScreen?.leading?.isOut == false)
    await MainActor.turn()
    #expect(stage.pane.swipes == FullScreenSwipes(leading: .slides(isOut: false), trailing: .slides(isOut: false)))
    stage.pane.events.slid(.leading, true)
    controller.send(.keys(.windows(.toggle)))
    stage.pane.events.touched()
    #expect(controller.state.fullScreen?.leading?.isOut == true)
    controller.send(.keys(.windows(.close)))
    stage.pane.events.touched()
    #expect(controller.state.fullScreen?.leading?.isOut == false)
    controller.send(.main(.toggleFullScreen))
    #expect(controller.state.fullScreen == nil)
    await MainActor.turn()
    #expect(stage.pane.swipes == FullScreenSwipes())
  }

  @Test("a Mac disconnected in full screen leaves it")
  func fullScreenEnds() async throws {
    let (controller, _, _, close) = try await controlling()
    defer { close() }
    controller.send(.main(.toggleFullScreen))
    #expect(controller.fullScreen.isOn && controller.state.fullScreen?.note != nil)
    controller.send(.main(.viewer(.leave)))
    await untilObserved { !controller.fullScreen.isOn }
    #expect(controller.state.fullScreen == nil)
  }

  @Test("a window tapped goes to the Mac to open, and the card closes")
  func opensAWindow() async throws {
    let (controller, _, mac, close) = try await controlling()
    defer { close() }
    _ = try await mac.name(Self.windows)
    await untilObserved { controller.stage?.visit.named.namesWindows == true }
    controller.send(.keys(.windows(.toggle)))
    controller.send(.keys(.windows(.open(9))))
    #expect(!controller.showsWindows)
    let opened = try await mac.opened()
    #expect(opened.what == .window && opened.number == 9)
  }

  // The person's row with the two keys for the windows on it.
  private static let row = KeyRowChoice(
    arrangement: KeyRowArrangement(left: [.palette, .windows], middle: [.lastWindow], more: [], arrows: true)
  )

  // A finger tapped a key, as the row tells it.
  private func tap(_ key: KeyRowKey, on controller: MobileController) {
    for event in [KeyRowEvent.press(key), .lift(key), .cancel(key)] {
      controller.send(.keys(event))
    }
  }

  @Test("the Windows key opens the card and closes it, lit meanwhile")
  func key() async throws {
    let (controller, _, _, close) = try await controlling()
    defer { close() }
    controller.preferences.keyRow = Self.row
    tap(.windows, on: controller)
    #expect(controller.showsWindows && controller.state.keys?.cap(for: .windows)?.isOn == true)
    tap(.windows, on: controller)
    #expect(!controller.showsWindows)
  }

  @Test("the bar has no button for the windows where the row has their key, watching and controlling alike")
  func barWithTheKey() async throws {
    let (controller, stage, _, close) = try await controlling()
    defer { close() }
    #expect(controller.state.windowItems?.windows != nil && controller.state.windowItems?.menuWindows == nil)
    controller.preferences.keyRow = Self.row
    for controls in [true, false] {
      await untilObserved { stage.pane.input.controlling == controls }
      #expect(controller.state.windowItems?.windows == nil && controller.state.windowItems?.menuWindows != nil)
      controller.send(.toggleControl)
    }
    controller.preferences.showKeys = .never
    #expect(controller.state.windowItems?.windows != nil && controller.state.windowItems?.menuWindows == nil)
  }

  @Test("Last Window has the Mac name its windows as the finger lands, then opens the one behind the front one")
  func lastWindow() async throws {
    let (controller, stage, mac, close) = try await controlling()
    defer { close() }
    _ = try await mac.name([])
    await untilObserved { stage.visit.named.namesWindows }
    for windows in [Self.windows, Self.windows.reversed()] {
      tap(.lastWindow, on: controller)
      _ = try await mac.name(windows)
      let opened = try await mac.opened()
      #expect(opened.what == .window && opened.number == windows[1].id)
    }
  }

  @Test("Last Window says so where the Mac never named a window")
  func silentLastWindow() async throws {
    let (controller, stage, _, close) = try await controlling()
    defer { close() }
    tap(.lastWindow, on: controller)
    #expect(stage.visit.shown?.chrome.note == "No windows came from Studio. It may need a newer Echo.")
  }

  @Test("Last Window says so where no window is behind the front one")
  func noLastWindow() async throws {
    let (controller, stage, mac, close) = try await controlling()
    defer { close() }
    _ = try await mac.name([])
    await untilObserved { stage.visit.named.namesWindows }
    tap(.lastWindow, on: controller)
    _ = try await mac.name([Self.windows[0]])
    await untilObserved { stage.visit.shown?.chrome.note == "Studio has no other window open." }
  }
}
