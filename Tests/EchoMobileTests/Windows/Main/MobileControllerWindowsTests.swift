import CoreGraphics
import EchoFront
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoMobile
@testable import EchoUI

/// The card of the Mac's windows over a whole window, controlling Studio.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct MobileControllerWindowsTests {
  private let clock = ManualClock()
  private static let windows = [
    MacWindow.sample(id: 7, app: "Numbers", title: "Budget"),
    MacWindow.sample(id: 9, app: "Mail", title: "Inbox"),
  ]

  private func controlling() async throws -> (MobileController, StageController, NamingMac, @Sendable () -> Void) {
    try await MobileController.controllingStudio(clock: clock)
  }

  @Test("the button stands watching and controlling alike, and while watching takes control, then opens the card")
  func fromWatching() async throws {
    let (controller, stage, _, close) = try await controlling()
    defer { close() }
    let button = try #require(controller.keys?.windowsButton)
    controller.send(.toggleControl)
    await untilObserved { !stage.pane.input.controlling }
    #expect(controller.keys?.windowsButton == button && button.isEnabled)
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
    #expect(controller.keys?.windowsButton?.isOpen == true)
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
    // The card's own observer hears it a turn after.
    await MainActor.turn()
    controller.send(.keys(.windows(.sees(7, CGSize(width: 300, height: 162), tile: UUID()))))
    let first = try await mac.pictureWanted()
    #expect(first.ask == newest)
    try await mac.answer(first)
    let second = try await mac.pictureWanted()
    #expect(Set([first.window, second.window]) == [7, 9])
  }

  @Test("an app's icon is asked for only once the windows stand on the card, and their pictures from the start")
  func icons() async throws {
    let (controller, stage, mac, close) = try await controlling()
    defer { close() }
    _ = try await mac.name(Self.windows)
    await untilObserved { stage.visit.named.namesWindows }
    controller.send(.keys(.windows(.toggle)))
    let newest = try await mac.name(Self.windows).ask
    await untilObserved { stage.visit.named.answered == newest }
    // The card's own observer hears it a turn after.
    await MainActor.turn()
    controller.send(.keys(.windows(.sees(7, CGSize(width: 300, height: 162), tile: UUID()))))
    #expect(try await mac.seenWanted() == 7)
    stage.windows.came(nil, of: 7, ask: newest)
    controller.send(.keys(.windows(.sees(9, CGSize(width: 300, height: 162), tile: UUID()))))
    #expect(try await mac.seenWanted() == 9)
    let card = UUID()
    stage.windows.pictures.hold(for: card, opens: true)
    stage.windows.pictures.release(for: card, standing: true)
    #expect(try await mac.seenWanted() == nil)
  }

  @Test("the last pictures stay through the command palette, until the Mac names its windows without them")
  func keepsPictures() async throws {
    let (controller, stage, mac, close) = try await controlling()
    defer { close() }
    _ = try await mac.name(Self.windows)
    await untilObserved { controller.stage?.visit.named.namesWindows == true }
    // The card's own observer hears it a turn after.
    await MainActor.turn()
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
    await untilObserved { controller.keys?.windowsButton != nil }
    controller.preferences.fullScreen.taught = true
    controller.send(.main(.toggleFullScreen))
    #expect(controller.state.fullScreen?.leading?.isOut == true)
    stage.pane.events.touched()
    #expect(controller.state.fullScreen?.leading?.isOut == false)
    await MainActor.turn()
    #expect(stage.pane.swipes == FullScreenSwipes(leading: .slides(isOut: false), trailing: .slides(isOut: false)))
    controller.send(.fullScreen(.brought(.leading)))
    controller.send(.keys(.windows(.toggle)))
    stage.pane.events.touched()
    #expect(controller.state.fullScreen?.leading?.isOut == true)
    controller.send(.keys(.windows(.close)))
    stage.pane.events.touched()
    #expect(controller.state.fullScreen?.leading?.isOut == false)
    stage.pane.events.pinchedOut()
    #expect(controller.state.fullScreen == nil)
    await MainActor.turn()
    #expect(stage.pane.swipes == FullScreenSwipes())
  }

  @Test("the picture goes to a window opened, from the card or Actions, only while Zoom to Window is on")
  func zoomsAsChosen() async throws {
    let (controller, stage, mac, close) = try await controlling()
    defer { close() }
    _ = try await mac.name(Self.windows)
    await untilObserved { controller.stage?.visit.named.namesWindows == true }
    for zooms in [true, false] {
      controller.send(.keys(.windows(.zooms(zooms))))
      controller.send(.keys(.windows(.open(9))))
      _ = try await mac.opened()
      #expect((stage.pane.chosenWindow?.id == 9) == zooms)
      stage.pane.leaveWindow()
      let named = stage.visit.named
      let window = try #require(named.windows.first { $0.id == 9 })
      controller.open(MacThing(kind: .window(display: window.display), ask: named.ask, number: 9), called: "")
      _ = try await mac.opened()
      #expect((stage.pane.chosenWindow?.id == 9) == zooms)
    }
  }

  @Test("a window tapped goes to the Mac to open, the picture to where the Mac says it stands, and the card closes")
  func opensAWindow() async throws {
    let (controller, stage, mac, close) = try await controlling()
    defer { close() }
    let (zooms, zoom) = AsyncStream<Void>.makeStream()
    stage.pane.stage.zoom = { _, _, _ in
      zoom.yield()
      return .noStage
    }
    _ = try await mac.name(Self.windows)
    await untilObserved { controller.stage?.visit.named.namesWindows == true }
    controller.send(.keys(.windows(.toggle)))
    controller.send(.keys(.windows(.open(9))))
    #expect(!controller.showsWindows)
    let opened = try await mac.opened()
    #expect(opened.what == .window && opened.number == 9)
    let place = try #require(Region(x: 0, y: 0, width: 20_000, height: 20_000))
    try await mac.places(WindowPlaced(window: 9, display: 1, place: place))
    for await _ in zooms {
      break
    }
    #expect(stage.pane.chosenWindow?.place == place.shares)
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

  @Test("the windows' button with the list of Macs over the picture puts the list away, and the card opens")
  func buttonUnderTheList() async throws {
    let (controller, stage, _, close) = try await controlling()
    defer { close() }
    controller.send(.oneColumn(false))
    controller.send(.columns(.both))
    await untilObserved { !stage.pane.input.controlling }
    controller.send(.keys(.windows(.toggle)))
    await untilObserved { controller.showsWindows }
    #expect(controller.state.columns == .page && stage.pane.input.controlling)
  }

  @Test("a window opened on another display is gone to there, but not once the person chooses a display themselves")
  func anotherDisplay() async throws {
    let (controller, stage, mac, close) = try await controlling()
    defer { close() }
    _ = try await mac.name([.sample(id: 7, display: 2, app: "Numbers", title: "Budget")])
    await untilObserved { stage.visit.named.namesWindows }
    controller.send(.keys(.windows(.open(7))))
    #expect(stage.pane.chosenWindow?.id == 7)
    controller.send(.main(.viewer(.showDisplay(2))))
    #expect(stage.pane.chosenWindow == nil)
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
