import EchoFront
import EchoFrontTestSupport
import EchoLink
import EchoTestSupport
import EchoUI
import Foundation
import Testing

@testable import EchoApp
@testable import EchoFront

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

  @Test("Studio gone from the list hides the question though the picture stays covered, and Switch opens nothing")
  func destinationGone() async throws {
    let (main, store) = try await asking()
    try await store.stopOpening(Self.studio.key)
    await main.echo.refreshMacs()
    #expect(answers(main) == Answers(prompt: nil, covered: true, escape: nil))
    main.send(.confirmSwitch)
    #expect(main.session.switching == nil)
    #expect(main.echo.viewer?.visit.visiting == nil)
    #expect(answers(main) == Answers(prompt: nil, covered: false, escape: nil))
  }

  @Test("Studio listed again brings the question back, and Switch opens it")
  func destinationBack() async throws {
    let (main, store) = try await asking()
    try await store.stopOpening(Self.studio.key)
    await main.echo.refreshMacs()
    try await store.remember(Self.studio)
    await main.echo.refreshMacs()
    #expect(answers(main) == Self.asked)
    main.send(.confirmSwitch)
    #expect(main.echo.viewer?.visit.visiting == "Studio.local")
    main.echo.viewer?.visit.disconnect()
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

  private func answers(_ main: MainController) -> Answers {
    Answers(
      prompt: main.state.prompt?.title,
      covered: main.echo.viewer?.visit.covered == true,
      escape: MainKeys.event(
        keyCode: KeyCode.escape,
        hasModifiers: false,
        prompting: main.prompting,
        overlayShown: main.overlayShown
      )
    )
  }

  // The visit to Office with this serial, which let this Mac in, as the window shows it.
  private static func officeVisit(serial: Int, onStage: Bool) -> VisitShown {
    VisitShown(
      address: "Office.local",
      choiceID: ListedMac.choiceID(key: office.key),
      serial: serial,
      chrome: ViewerPresenter.chrome(
        ChromeFacts(
          macs: VisitMacs(own: "Office", id: "", thisDevice: "home", looks: MacLooks(), here: .mac),
          phase: .connecting,
          mode: .watching,
          scale: .fit,
          showsStats: false,
          connectingShown: true,
          reconnectingShown: false,
          stillWaiting: false,
          passingNote: nil,
          pairAgainFailed: nil,
          routed: false,
          keys: ControlShortcut.standard.shown,
          keysCapped: ControlShortcut.standard.capped
        )
      ),
      letIn: true,
      ended: false,
      onStage: onStage,
      pulse: 0
    )
  }
}
