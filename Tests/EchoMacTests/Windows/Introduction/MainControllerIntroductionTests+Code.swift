import EchoFrontTestSupport
import EchoHost
import EchoLink
import EchoTestSupport
import EchoUI
import Testing

@testable import EchoFront
@testable import EchoMac

extension MainControllerIntroductionTests {
  // A sheet for a code whose window never comes up.
  private var sheet: PairCodeSheet {
    PairCodeSheet(
      attached: { nil },
      conceal: {},
      pressOrigin: { nil },
      announce: { _ in },
      whenEnded: { _ in {} }
    )
  }

  // The introduction's last page with its own sheet for a code.
  private func lastPage(settings: @escaping (SettingsEvent) -> Void = { _ in }) async throws -> MainController {
    let main = MainController.bare(choices(at: .add), thisMac: .success(try await home()), settings: settings)
    main.introduction.makePairCode(
      on: sheet,
      sharing: PairCodeSharing(
        isOn: { true },
        asking: { nil },
        isAway: { false },
        newInvite: { nil },
        endInvites: {},
        isFull: { false },
        isClosed: { false },
        letHear: { _ in },
        letUnlock: { _ in }
      ),
      hidden: HiddenWindows()
    )
    return main
  }

  private func showsCode(_ main: MainController) -> Bool? {
    main.state.introduction?.showsCode
  }

  @Test("Show Code opens and closes this window's own sheet; every other row does what it does in Settings")
  func codeSheet() async throws {
    var asked: [SettingsEvent] = []
    let main = try await lastPage { asked.append($0) }
    main.send(.introduction(.settings(.showPairCode)))
    #expect(showsCode(main) == true)
    main.send(.introduction(.settings(.closePairCode)))
    #expect(showsCode(main) == false)
    main.send(.introduction(.settings(.getTailscale)))
    #expect(asked == [.getTailscale])
  }

  @Test("the sheet with a code goes as a visit starts, and as something is paired, which leaves the page")
  func codeSheetGoes() async throws {
    let main = try await lastPage()
    await untilObserved { main.echo.macsKnown != nil }
    main.send(.introduction(.settings(.showPairCode)))
    let phone = PairedMac(name: "phone", address: nil, key: .sample("phone"), mayConnectHere: true)
    try await main.echo.thisMac?.store.remember(phone)
    await main.echo.refreshMacs()
    await untilObserved { showsCode(main) == false }
    #expect(main.state.introduction?.frame.step == .add)
    main.send(.introduction(.settings(.showPairCode)))
    #expect(showsCode(main) == true)
    main.echo.viewer?.visit.shown = .office(letIn: false)
    await untilObserved { showsCode(main) == false }
  }

  @Test("a code asked for before the last page, as from Settings, starts the sharing that waits for that page")
  func codeStartsSharing() async throws {
    let preferences = choices(at: .allow)
    preferences.shareThisMac = true
    let held = HeldServing()
    defer { held.endAll() }
    let main = MainController.bare(preferences, thisMac: .success(try await home()), serving: held.serving)
    let presence = Presence(from: .at(locked: false, onConsole: true))
    main.introduction.makePairCode(on: sheet, sharing: .live(main.echo, presence: presence), hidden: HiddenWindows())
    #expect(main.echo.service == nil)
    main.introduction.pairCode?.ask()
    await held.ran(1)
  }

  @Test("the sheet with a code goes as the page does, and as the window closes")
  func codeSheetGoesWithPage() async throws {
    let main = try await lastPage()
    main.send(.introduction(.settings(.showPairCode)))
    main.send(.introduction(.back))
    await untilObserved { main.introduction.code == nil }
    main.send(.introduction(.next))
    main.send(.introduction(.settings(.showPairCode)))
    #expect(main.introduction.code?.isShown == true)
    main.closed()
    #expect(main.introduction.code == nil)
  }
}
