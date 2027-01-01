import EchoFront
import EchoLink
import EchoTestSupport
import Testing

@testable import EchoMac

/// Control, Sound and Unlock on a remembered device, with macOS's confirmation of the owner faked.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LeavePressTests {
  private let echo = EchoController.keyless(Preferences(PreferenceStore.inMemory()))
  private let key = KeyHash.sample("Maya’s iPhone")

  @Test(
    "a programmatic press lets a device control, hear or unlock this Mac only once the owner confirms",
    arguments: [LeavePress.Leave.control, .hear, .unlock]
  )
  func yesNeedsOwner(_ leave: LeavePress.Leave) async {
    let (asked, ask) = AsyncStream<Void>.makeStream()
    let (answer, _) = AsyncStream<Bool>.makeStream()
    let press = LeavePress(leave, echo: echo) { _ in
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
    #expect(answers(leave) == nil)
    press.stop()
  }

  @Test("only the owner's yes lets a device, and not once a later answer for that device came while it was asked")
  func grantsOnYesAlone() {
    #expect(LeavePress.grants(confirmed: true, answersThen: 1, answersNow: 1))
    #expect(!LeavePress.grants(confirmed: false, answersThen: 1, answersNow: 1))
    #expect(!LeavePress.grants(confirmed: true, answersThen: 1, answersNow: 2))
  }

  @Test("a no never waits for confirmation", arguments: [LeavePress.Leave.control, .hear, .unlock])
  func noAtOnce(_ leave: LeavePress.Leave) {
    let press = LeavePress(leave, echo: echo) { _ in
      Issue.record("a no asked the owner to confirm")
      return false
    }
    press.answer(key, name: "Maya’s iPhone", allows: false, from: .elsewhere)
    #expect(answers(leave) == 1)
  }

  @Test("a no to control is an answer on unlocking too, so a yes to that still waiting for the owner goes nowhere")
  func noControlNoUnlock() {
    echo.send(.letControl(key, false))
    #expect(echo.unlockAnswers[key] == 1)
    echo.send(.letControl(key, true))
    #expect(echo.unlockAnswers[key] == 1)
  }

  @Test("a no for another device leaves macOS's dialog up, whose yes still counts for the device it is for")
  func noForAnother() async {
    let (asked, ask) = AsyncStream<Void>.makeStream()
    let (answer, confirm) = AsyncStream<Bool>.makeStream()
    // Told as the owner's yes is about to count, and over at once if the dialog was taken away.
    let (counts, count) = AsyncStream<Void>.makeStream()
    let press = LeavePress(.hear, echo: echo) { _ in
      ask.yield()
      for await confirmed in answer {
        return confirmed
      }
      count.finish()
      return false
    }
    press.answer(key, name: "Maya’s iPhone", allows: true, from: .elsewhere) {
      count.yield()
      return true
    }
    for await _ in asked {
      break
    }
    press.answer(KeyHash.sample("Studio"), name: "Studio", allows: false, from: .person)
    confirm.yield(true)
    for await _ in counts {
      break
    }
    #expect(echo.hearAnswers[key] == 1)
  }

  private func answers(_ leave: LeavePress.Leave) -> Int? {
    switch leave {
    case .control: echo.controlAnswers[key]
    case .hear: echo.hearAnswers[key]
    case .unlock: echo.unlockAnswers[key]
    }
  }
}
