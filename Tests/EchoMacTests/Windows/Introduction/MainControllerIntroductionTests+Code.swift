import EchoFrontTestSupport
import EchoHost
import EchoLink
import EchoTestSupport
import EchoUI
import Testing

@testable import EchoFront
@testable import EchoMac

extension MainControllerIntroductionTests {
  // The introduction's last page with its own sheet for a code, whose window never comes up.
  private func lastPage(settings: @escaping (SettingsEvent) -> Void = { _ in }) async throws -> MainController {
    let main = MainController.bare(choices(at: .add), thisMac: .success(try await home()), settings: settings)
    main.makePairCode(
      on: PairCodeSheet(
        attached: { nil },
        conceal: {},
        pressOrigin: { nil },
        announce: { _ in },
        whenEnded: { _ in {} }
      ),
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
    main.introduce(.settings(.showPairCode))
    #expect(showsCode(main) == true)
    main.introduce(.settings(.closePairCode))
    #expect(showsCode(main) == false)
    main.introduce(.settings(.getTailscale))
    #expect(asked == [.getTailscale])
  }

  @Test("the sheet with a code goes as a visit starts, and as something is paired, which leaves the page")
  func codeSheetGoes() async throws {
    let main = try await lastPage()
    await untilObserved { main.echo.macsKnown != nil }
    main.introduce(.settings(.showPairCode))
    let phone = PairedMac(name: "phone", address: nil, key: .sample("phone"), mayConnectHere: true)
    try await main.echo.thisMac?.store.remember(phone)
    await main.echo.refreshMacs()
    await untilObserved { showsCode(main) == false }
    #expect(main.state.introduction?.frame.step == .add)
    main.introduce(.settings(.showPairCode))
    #expect(showsCode(main) == true)
    main.echo.viewer?.visit.shown = .office(letIn: false)
    await untilObserved { showsCode(main) == false }
  }

  @Test("the sheet with a code goes as the page does, and as the window closes")
  func codeSheetGoesWithPage() async throws {
    let main = try await lastPage()
    main.introduce(.settings(.showPairCode))
    main.introduce(.back)
    await untilObserved { main.code == nil }
    main.introduce(.next)
    main.introduce(.settings(.showPairCode))
    #expect(main.code?.isShown == true)
    main.closed()
    #expect(main.code == nil)
  }
}
