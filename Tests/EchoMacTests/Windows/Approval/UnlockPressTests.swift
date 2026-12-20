import EchoFront
import EchoLink
import EchoTestSupport
import Testing

@testable import EchoMac

/// Unlock on a remembered device, with macOS's confirmation of the owner faked.
@MainActor
struct UnlockPressTests {
  private let echo = EchoController.keyless(Preferences(PreferenceStore.inMemory()))
  private let key = KeyHash.sample("Maya’s iPhone")

  @Test("a programmatic press can't turn on Unlock without the owner confirming", .timeLimit(.minutes(1)))
  func onNeedsOwner() async {
    let (asked, ask) = AsyncStream<Void>.makeStream()
    let (answer, _) = AsyncStream<Bool>.makeStream()
    let press = UnlockPress(echo: echo) { _ in
      ask.yield()
      for await confirmed in answer {
        return confirmed
      }
      return false
    }
    press.answer(key, name: "Maya’s iPhone", allows: true, from: .elsewhere)
    for await _ in asked {
      break
    }
    #expect(echo.unlockAnswers[key] == nil)
    press.stop()
  }

  @Test("only the owner's yes turns Unlock on, and not once a later answer for that device came while it was asked")
  func grantsOnYesAlone() {
    #expect(UnlockPress.grants(confirmed: true, answersThen: 1, answersNow: 1))
    #expect(!UnlockPress.grants(confirmed: false, answersThen: 1, answersNow: 1))
    #expect(!UnlockPress.grants(confirmed: true, answersThen: 1, answersNow: 2))
  }

  @Test("turning Unlock off never waits for confirmation")
  func offAtOnce() {
    let press = UnlockPress(echo: echo) { _ in
      Issue.record("Unlock off asked the owner to confirm")
      return false
    }
    press.answer(key, name: "Maya’s iPhone", allows: false, from: .elsewhere)
    #expect(echo.unlockAnswers[key] == 1)
  }
}
