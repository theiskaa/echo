import AppKit
import EchoFront
import EchoFrontTestSupport
import EchoLink
import EchoTestSupport
import EchoUI
import Foundation
import Testing

@testable import EchoFront
@testable import EchoMac

extension MainControllerTests {
  // What the window answers while a Mac picked over a visit waits on the question, each on its own: the question's
  // title, whether the picture is covered, and what Esc alone does.
  struct Answers: Equatable {
    var prompt: String?
    var covered: Bool
    var escape: MainEvent?
  }

  private static let office = PairedMac(
    name: "Office",
    address: "Office.local",
    key: .sample("Office"),
    mayConnectHere: false
  )
  private static let studio = PairedMac(
    name: "Studio",
    address: "Studio.local",
    key: .sample("Studio"),
    mayConnectHere: false
  )
  private static let asked = Answers(prompt: MainWords.leave("Office", for: "Studio"), covered: true, escape: .stay)

  @Test("Studio picked over a visit on the card is asked about, covering the picture, and Switch opens it")
  func asks() async throws {
    let (main, _) = try await asking()
    #expect(answers(main) == Self.asked)
    main.send(.confirmSwitch)
    #expect(main.session.switching == nil)
    #expect(main.session.chosen == .mac(choiceID: ListedMac.choiceID(key: Self.studio.key)))
    #expect(main.echo.viewer?.visit.visiting == "Studio.local")
    main.echo.viewer?.visit.disconnect()
  }

  @Test("Studio gone from the list puts the question away and uncovers the picture, and Switch opens nothing")
  func destinationGone() async throws {
    let (main, store) = try await asking()
    try await store.stopOpening(Self.studio.key)
    await main.echo.refreshMacs()
    await eventually { main.session.switching == nil }
    #expect(answers(main) == Answers(prompt: nil, covered: false, escape: nil))
    main.send(.confirmSwitch)
    #expect(main.echo.viewer?.visit.visiting == nil)
  }

  @Test("Studio found at another address under its key is still asked about, and Switch opens it there")
  func destinationMoved() async throws {
    let (main, store) = try await asking()
    var moved = Self.studio
    moved.address = "Studio-2.local"
    try await store.remember(moved)
    await main.echo.refreshMacs()
    #expect(answers(main) == Self.asked)
    main.send(.confirmSwitch)
    #expect(main.echo.viewer?.visit.visiting == "Studio-2.local")
    main.echo.viewer?.visit.disconnect()
  }

  @Test("a double-click opens the Mac of its row, and on another one over a picture asks once and leaves nothing")
  func doubleClick() async throws {
    let (main, _) = try await asking()
    main.send(.press(row: "Studio.local"))
    #expect(answers(main) == Self.asked)
    main.echo.viewer?.visit.shown = nil
    main.send(.main(.select(.mac("Studio.local"))))
    main.send(.press(row: "Office.local"))
    #expect(main.echo.viewer?.visit.visiting == nil)
    main.send(.press(row: "Studio.local"))
    #expect(main.echo.viewer?.visit.visiting == "Studio.local")
    main.echo.viewer?.visit.disconnect()
  }

  @Test("the second click on a Mac in the sidebar over the card opens it, as the first put its row away")
  func doubleClickOverCard() async throws {
    let (main, _) = try await asking()
    let window = MainWindow.bare(main)
    main.echo.viewer?.visit.shown = nil
    main.send(.select(.mac("Studio.local")))
    #expect(!main.clicked(count: 2))
    main.resized(to: CGSize(width: 600, height: 600))
    let choose = {
      main.toggleSidebar()
      main.send(.select(.mac("Studio.local")))
    }
    choose()
    #expect(!main.overlayShown)
    // A click elsewhere comes between, so the next double-click is what it lands on's.
    #expect(!main.clicked(count: 1) && !main.clicked(count: 2))
    #expect(main.echo.viewer?.visit.visiting == nil)
    choose()
    window.sendEvent(try secondClick(in: window))
    #expect(main.echo.viewer?.visit.visiting == "Studio.local")
    main.echo.viewer?.visit.disconnect()
  }

  @Test(
    "a Mac first let in here keeps the card until its picture comes, whether its visit knew its key or its address",
    arguments: ["Studio.local", ListedMac.choiceID(key: .sample("Studio"))]
  )
  func pairedInItsVisit(known: String) async throws {
    let (main, _) = try await asking(onStage: false)
    main.echo.viewer?.visit.shown = .office(letIn: false, address: "Studio.local", choiceID: known)
    // The question goes as the window sees the visit.
    await eventually { main.session.switching == nil }
    main.session.chosen = .mac(choiceID: "Studio.local")
    let key = ListedMac.choiceID(key: Self.studio.key)
    main.echo.viewer?.visit.shown = .office(onStage: false, address: "Studio.local", choiceID: key)
    await eventually { main.session.chosen == .mac(choiceID: key) }
    #expect(main.state.sidebar.selected == .mac("Studio.local"))
  }

  @Test("a visit replaced hides the question at once, and the picture is uncovered once the window sees the new one")
  func visitReplaced() async throws {
    let (main, _) = try await asking()
    main.echo.viewer?.visit.shown = Self.officeVisit(serial: 2, onStage: true)
    #expect(answers(main) == Answers(prompt: nil, covered: true, escape: nil))
    await eventually { main.session.switching == nil }
    #expect(answers(main) == Answers(prompt: nil, covered: false, escape: nil))
    main.send(.confirmSwitch)
    #expect(main.echo.viewer?.visit.visiting == nil)
  }

  @Test("Studio picked once Office let this Mac in, before its first picture, is asked about, and Switch opens it")
  func beforeTheFirstPicture() async throws {
    let (main, _) = try await asking(onStage: false)
    #expect(answers(main) == Self.asked)
    main.send(.confirmSwitch)
    #expect(main.echo.viewer?.visit.visiting == "Studio.local")
    main.echo.viewer?.visit.disconnect()
  }

  // The window over a visit to Office that let this Mac in, its picture on the card as `onStage` says, Office and
  // Studio paired, and Studio's row then picked; with the list of paired Macs.
  private func asking(onStage: Bool = true) async throws -> (MainController, PairedMacsStore) {
    let identity = Identity.sample("home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(Self.office)
    try await store.remember(Self.studio)
    let main = MainController.bare(
      Preferences(PreferenceStore.inMemory()),
      thisMac: .success(ThisMac(name: "home", identity: identity, store: store)),
      visit: Self.officeVisit(serial: 1, onStage: onStage)
    )
    await main.echo.refreshMacs()
    main.send(.select(.mac("Studio.local")))
    return (main, store)
  }

  // The press of the second click in one place, as a window hears it.
  private func secondClick(in window: NSWindow) throws -> NSEvent {
    let press = NSEvent.mouseEvent(
      with: .leftMouseDown,
      location: .zero,
      modifierFlags: [],
      timestamp: .zero,
      windowNumber: window.windowNumber,
      context: nil,
      eventNumber: 0,
      clickCount: 2,
      pressure: 1
    )
    return try #require(press)
  }

  private func answers(_ main: MainController) -> Answers {
    Answers(
      prompt: main.state.prompt?.title,
      covered: main.echo.viewer?.visit.covered == true,
      escape: MainKeys.escape(
        prompting: main.prompting,
        overlayShown: main.overlayShown,
        connecting: main.connecting,
        isRepeat: false
      )
    )
  }

  // The visit to Office with this serial, which let this Mac in, as the window shows it.
  private static func officeVisit(serial: Int, onStage: Bool) -> VisitShown {
    VisitShown.office(
      serial: serial,
      onStage: onStage,
      address: "Office.local",
      choiceID: ListedMac.choiceID(key: office.key),
      device: "home"
    )
  }
}
