import EchoFront
import EchoFrontTestSupport
import EchoHost
import EchoLink
import EchoTestSupport
import Testing

@testable import EchoMac

/// The choices beside Allow: where they start for each request, which one each switch changes, and what the service is
/// told once the person answers.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct EchoControllerPromptTests {
  private let first = PairingRequest(name: "work", code: SampleCode.code, device: .mac)
  private let second = PairingRequest(scanned: "Maya’s iPhone", device: .iPhone)

  @Test("each request starts its choices afresh, control as Settings has it, and keeps nothing chosen for the last")
  func startsAfresh() async {
    let preferences = Preferences(PreferenceStore.inMemory())
    let echo = EchoController.keyless(preferences)
    await echo.heard(.asking(first))
    #expect(echo.prompt == PromptChoice())
    echo.send(.promptHear(true))
    echo.send(.promptUnlock(true))
    echo.send(.remember(false))
    preferences.newMacsControl = false
    await echo.heard(.asking(second))
    #expect(echo.prompt == PromptChoice(control: false))
  }

  @Test("each switch beside Allow changes its own choice alone, and Allow gives the device exactly those")
  func givesWhatWasChosen() async throws {
    let held = HeldServing()
    defer { held.endAll() }
    let echo = EchoController.sharing(held)
    await echo.heard(.asking(first))
    let presses: [(press: EchoAction, choice: PromptChoice)] = [
      (.promptControl(false), PromptChoice(control: false)),
      (.promptControl(true), PromptChoice()),
      (.remember(false), PromptChoice(remember: false)),
      (.remember(true), PromptChoice()),
      (.promptHear(true), PromptChoice(hear: true)),
      (.promptHear(false), PromptChoice()),
      (.promptUnlock(true), PromptChoice(unlock: true)),
    ]
    for (press, choice) in presses {
      echo.send(press)
      #expect(echo.prompt == choice)
      #expect(try await given(first, by: echo, to: held) == choice)
    }
    // Neither Sound nor Unlock goes to a device let in once, though the switches keep what was chosen.
    echo.send(.promptHear(true))
    echo.send(.remember(false))
    #expect(try await given(first, by: echo, to: held) == PromptChoice(remember: false))
  }

  @Test("Don't Allow tells the service no for the request it was pressed for")
  func declined() async throws {
    let held = HeldServing()
    defer { held.endAll() }
    let echo = EchoController.sharing(held)
    await echo.heard(.asking(first))
    echo.send(.decline(id: first.id))
    await held.decided.until { !held.decided.all.isEmpty }
    let decision = try held.decided.told(0)
    #expect(!decision.allowed)
    #expect(decision.id == first.id)
  }

  // What the service is told the device is given, once Allow is pressed for its request.
  private func given(
    _ request: PairingRequest,
    by echo: EchoController,
    to held: HeldServing
  ) async throws -> PromptChoice {
    let before = held.decided.all.count
    echo.send(.allow(id: request.id))
    await held.decided.until { held.decided.all.count > before }
    let decision = try held.decided.told(before)
    #expect(decision.allowed)
    #expect(decision.id == request.id)
    return decision.choice
  }
}
