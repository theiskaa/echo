import EchoFront
import EchoFrontTestSupport
import EchoHost
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMac

/// The prompt, on the clock it is given, its card never shown.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct ApprovalControllerTests {
  private let clock = ManualClock()
  private let echo = EchoController.keyless(Preferences(PreferenceStore.inMemory()))
  private let steps = CardSteps()
  private let first = PairingRequest(name: "work", code: SampleCode.code, device: .mac)
  private let second = PairingRequest(
    name: "studio",
    code: PairingCode(
      host: KeyHash.sample("host key"),
      viewer: KeyHash.sample("another viewer's key"),
      hostValue: PairingBytes(InlineArray { UInt8($0) }),
      viewerValue: PairingBytes(InlineArray { UInt8($0) })
    ),
    device: .mac
  )

  private func prompt() -> ApprovalController {
    ApprovalController(echo: echo, onScreen: steps.onScreen, clock: clock)
  }

  // The prompt gone, and with it its waits.
  private func leave(_ prompt: ApprovalController) async {
    let before = steps.told.all.count
    await echo.heard(HostState())
    await steps.told.until { [told = steps.told] in told.all.count > before }
  }

  @Test("a new request takes the keyboard from the last one's prompt, and a redraw of the same one leaves it")
  func keyboardTaken() async {
    let prompt = prompt()
    await echo.heard(.asking(first))
    await steps.shown(1)
    steps.isKey = true
    echo.send(.promptUnlock(true))
    await steps.shown(2)
    await echo.heard(.asking(second))
    await steps.shown(3)
    #expect(steps.told.all.suffix(4) == [.show, .show, .drop, .show])
    await leave(prompt)
  }

  @Test("the prompt is redrawn once each second, however often it changed and whoever asks now")
  func oneCountdown() async {
    let prompt = prompt()
    await echo.heard(.asking(first))
    await steps.shown(1)
    echo.send(.promptUnlock(true))
    await steps.shown(2)
    await echo.heard(.asking(second))
    await steps.shown(3)
    for tick in 1...3 {
      await clock.until(asleep: .seconds(1))
      clock.advance(by: .seconds(1))
      await steps.shown(3 + tick)
    }
    #expect(steps.told.all.count { $0 == .show } == 6)
    await leave(prompt)
  }

  @Test("a request nobody answered in time says that it ran out, without the keyboard, for a moment")
  func saysItRanOut() async {
    let prompt = prompt()
    await echo.heard(.asking(first))
    await steps.shown(1)
    steps.isKey = true
    let before = steps.told.all.count
    clock.advance(by: .seconds(59))
    await echo.heard(HostState())
    await clock.until(asleep: Motion.promptRanOut)
    let since = steps.told.all.dropFirst(before)
    #expect(since.filter { $0 != .show } == [.drop, .swap])
    #expect(steps.window?.accessibilityTitle() == ApprovalPresenter.ranOut(first).title)
    clock.advance(by: Motion.promptRanOut)
    await steps.told.until { [told = steps.told] in told.last == .hide }
    withExtendedLifetime(prompt) {}
  }
}
